create index analytics_events_retention_idx on public.analytics_events (occurred_at);

drop policy analytics_daily_read on public.analytics_daily;
create policy analytics_daily_read on public.analytics_daily for select to authenticated using (
    (select private.is_super_admin()) or (unit_id is not null and private.can_manage_unit(unit_id))
    or (unit_id is null and private.can_manage_shared_content(restaurant_id))
);

create function private.aggregate_analytics_event()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
    insert into public.analytics_daily (day, restaurant_id, unit_id, menu_id, category_id, product_id, event_type, device, referrer_host, event_count)
    values ((new.occurred_at at time zone 'UTC')::date, new.restaurant_id, new.unit_id, new.menu_id, new.category_id, new.product_id, new.event_type, new.device, new.referrer_host, 1)
    on conflict (day, restaurant_id, unit_id, menu_id, category_id, product_id, event_type, device, referrer_host)
    do update set event_count = public.analytics_daily.event_count + 1;
    return new;
end;
$$;

revoke all on function private.aggregate_analytics_event() from public, anon, authenticated;
create trigger aggregate_analytics_event after insert on public.analytics_events
for each row execute function private.aggregate_analytics_event();

create function public.record_analytics_page(
    event_id uuid, target_restaurant uuid, target_unit uuid, target_menu uuid,
    target_category uuid, target_product uuid, visitor_device public.analytics_device, source_host text
)
returns boolean language plpgsql security invoker set search_path = '' as $$
begin
    if not exists (select 1 from public.restaurants where id = target_restaurant and status = 'active') then return false; end if;
    if target_unit is not null and not exists (
        select 1 from public.restaurant_units where id = target_unit and restaurant_id = target_restaurant and status = 'active'
    ) then return false; end if;
    if target_menu is not null and not exists (
        select 1 from public.unit_menus assignment join public.menus menu on menu.id = assignment.menu_id
        where assignment.restaurant_id = target_restaurant and assignment.unit_id = target_unit and assignment.menu_id = target_menu
        and assignment.enabled and menu.publication_status = 'published'
    ) then return false; end if;
    if target_category is not null and not exists (
        select 1 from public.menu_categories where id = target_category and menu_id = target_menu and restaurant_id = target_restaurant
    ) then return false; end if;
    if target_product is not null and not exists (
        select 1 from public.menu_category_products link join public.products product on product.id = link.product_id
        where link.product_id = target_product and link.menu_id = target_menu and link.restaurant_id = target_restaurant
        and product.publication_status = 'published'
    ) then return false; end if;
    if target_product is not null and target_category is not null then return false; end if;

    insert into public.analytics_events (id, restaurant_id, unit_id, menu_id, category_id, product_id, event_type, device, referrer_host)
    values (event_id, target_restaurant, target_unit, target_menu, target_category, target_product,
        case when target_product is not null then 'product_view'::public.analytics_event_type
             when target_category is not null then 'category_view'::public.analytics_event_type else 'access'::public.analytics_event_type end,
        visitor_device, nullif(left(source_host, 253), ''))
    on conflict (id) do nothing;
    return true;
end;
$$;

revoke all on function public.record_analytics_page(uuid, uuid, uuid, uuid, uuid, uuid, public.analytics_device, text) from public, anon, authenticated;
grant execute on function public.record_analytics_page(uuid, uuid, uuid, uuid, uuid, uuid, public.analytics_device, text) to service_role;

create extension if not exists pg_cron with schema pg_catalog;
select cron.schedule('menu-app-analytics-retention', '0 * * * *', $$delete from public.analytics_events where occurred_at < now() - interval '30 days'$$);
