create function public.analytics_report(start_day date, end_day date, target_restaurant uuid default null)
returns table (dimension text, label text, total bigint)
language sql stable security invoker set search_path = '' as $$
    with scoped as materialized (
        select * from public.analytics_daily
        where day between start_day and end_day and (target_restaurant is null or restaurant_id = target_restaurant)
    )
    select 'access'::text, 'Acessos'::text, coalesce(sum(event_count), 0)::bigint from scoped
    union all
    select 'category_view', 'Visualizações de categorias', coalesce(sum(event_count), 0)::bigint from scoped where event_type = 'category_view'
    union all
    select 'product_view', 'Visualizações de produtos', coalesce(sum(event_count), 0)::bigint from scoped where event_type = 'product_view'
    union all
    select 'day', day::text, sum(event_count)::bigint from scoped group by day
    union all
    select 'device', device::text, sum(event_count)::bigint from scoped group by device
    union all
    select 'referrer', coalesce(referrer_host, 'Acesso direto'), sum(event_count)::bigint from scoped group by referrer_host
    union all
    select 'unit', brand.name || ' · ' || coalesce(unit.name, 'Página da marca'), sum(source.event_count)::bigint
    from scoped source join public.restaurants brand on brand.id = source.restaurant_id
    left join public.restaurant_units unit on unit.id = source.unit_id
    group by brand.id, brand.name, unit.id, unit.name
    union all
    select 'category', concat_ws(' · ', case when target_restaurant is null then brand.name end, menu.name, category.name), sum(source.event_count)::bigint
    from scoped source join public.menu_categories category on category.id = source.category_id
    join public.restaurants brand on brand.id = source.restaurant_id join public.menus menu on menu.id = source.menu_id
    where source.event_type = 'category_view' group by brand.name, menu.name, category.id, category.name
    union all
    select 'product', concat_ws(' · ', case when target_restaurant is null then brand.name end, product.name), sum(source.event_count)::bigint
    from scoped source join public.products product on product.id = source.product_id join public.restaurants brand on brand.id = source.restaurant_id
    where source.event_type = 'product_view' group by brand.name, product.id, product.name;
$$;

revoke all on function public.analytics_report(date, date, uuid) from public, anon, authenticated;
grant execute on function public.analytics_report(date, date, uuid) to authenticated;
