create type public.analytics_event_type as enum ('access', 'category_view', 'product_view');
create type public.analytics_device as enum ('desktop', 'mobile', 'tablet', 'other');

create table public.media_processing_jobs (
    id uuid primary key default gen_random_uuid(),
    media_id uuid not null references public.product_media (id) on delete cascade,
    status public.media_processing_status not null default 'pending',
    attempts integer not null default 0 check (attempts >= 0),
    last_error text,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create index media_processing_jobs_status_idx on public.media_processing_jobs (status, created_at);
create trigger media_processing_jobs_updated_at before update on public.media_processing_jobs
for each row execute function private.set_updated_at();

create table public.analytics_events (
    id uuid primary key default gen_random_uuid(),
    restaurant_id uuid not null references public.restaurants (id) on delete cascade,
    unit_id uuid,
    menu_id uuid,
    category_id uuid,
    product_id uuid,
    event_type public.analytics_event_type not null,
    device public.analytics_device not null,
    referrer_host text,
    session_hash text,
    occurred_at timestamptz not null default now(),
    foreign key (unit_id, restaurant_id) references public.restaurant_units (id, restaurant_id) on delete cascade,
    foreign key (menu_id, restaurant_id) references public.menus (id, restaurant_id) on delete cascade,
    foreign key (category_id, menu_id, restaurant_id) references public.menu_categories (id, menu_id, restaurant_id) on delete cascade,
    foreign key (product_id, restaurant_id) references public.products (id, restaurant_id) on delete cascade,
    check (event_type <> 'category_view' or (unit_id is not null and menu_id is not null and category_id is not null)),
    check (event_type <> 'product_view' or (unit_id is not null and menu_id is not null and product_id is not null))
);

create index analytics_events_brand_time_idx on public.analytics_events (restaurant_id, occurred_at);
create index analytics_events_unit_time_idx on public.analytics_events (unit_id, occurred_at);

create table public.analytics_daily (
    id uuid primary key default gen_random_uuid(),
    day date not null,
    restaurant_id uuid not null references public.restaurants (id) on delete cascade,
    unit_id uuid,
    menu_id uuid,
    category_id uuid,
    product_id uuid,
    event_type public.analytics_event_type not null,
    device public.analytics_device not null,
    referrer_host text,
    event_count bigint not null check (event_count >= 0),
    unique nulls not distinct (day, restaurant_id, unit_id, menu_id, category_id, product_id, event_type, device, referrer_host),
    foreign key (unit_id, restaurant_id) references public.restaurant_units (id, restaurant_id) on delete cascade
);

create index analytics_daily_brand_day_idx on public.analytics_daily (restaurant_id, day);
create index analytics_daily_unit_day_idx on public.analytics_daily (unit_id, day);

alter table public.media_processing_jobs enable row level security;
alter table public.analytics_events enable row level security;
alter table public.analytics_daily enable row level security;

revoke all on public.media_processing_jobs, public.analytics_events, public.analytics_daily from anon, authenticated;
grant select on public.analytics_daily to authenticated;
grant all on public.media_processing_jobs, public.analytics_events, public.analytics_daily to service_role;
create policy analytics_daily_read on public.analytics_daily for select to authenticated
using ((select private.is_super_admin()) or (unit_id is not null and private.can_manage_unit(unit_id)));

insert into storage.buckets (id, name, public) values
    ('restaurant-assets', 'restaurant-assets', false),
    ('menu-media-originals', 'menu-media-originals', false);

create function private.storage_brand_id(object_name text)
returns uuid
language sql immutable set search_path = ''
as $$
    select case when split_part(object_name, '/', 1) ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
        then split_part(object_name, '/', 1)::uuid else null end;
$$;

revoke all on function private.storage_brand_id(text) from public, anon, authenticated;
grant execute on function private.storage_brand_id(text) to authenticated, service_role;

create policy restaurant_assets_read on storage.objects for select to authenticated
using (bucket_id in ('restaurant-assets', 'menu-media-originals')
    and private.can_manage_shared_content(private.storage_brand_id(name)));
create policy restaurant_assets_insert on storage.objects for insert to authenticated
with check (bucket_id in ('restaurant-assets', 'menu-media-originals')
    and private.can_manage_shared_content(private.storage_brand_id(name)));
create policy restaurant_assets_update on storage.objects for update to authenticated
using (bucket_id in ('restaurant-assets', 'menu-media-originals')
    and private.can_manage_shared_content(private.storage_brand_id(name)))
with check (bucket_id in ('restaurant-assets', 'menu-media-originals')
    and private.can_manage_shared_content(private.storage_brand_id(name)));
create policy restaurant_assets_delete on storage.objects for delete to authenticated
using (bucket_id in ('restaurant-assets', 'menu-media-originals')
    and private.can_manage_shared_content(private.storage_brand_id(name)));

alter table public.restaurants add constraint restaurant_asset_paths_own_brand check (
    (logo_path is null or split_part(logo_path, '/', 1) = id::text)
    and (cover_path is null or split_part(cover_path, '/', 1) = id::text)
);

alter table public.product_media add constraint product_media_paths_own_brand check (
    split_part(original_path, '/', 1) = restaurant_id::text
    and (optimized_path is null or split_part(optimized_path, '/', 1) = restaurant_id::text)
);

create function private.protect_media_processing_fields()
returns trigger
language plpgsql set search_path = ''
as $$
begin
    if (select auth.uid()) is null then return new; end if;
    if tg_op = 'INSERT' then
        if new.status <> 'pending' or new.optimized_path is not null then
            raise exception 'Somente o processamento de mídia pode concluir um arquivo.' using errcode = '42501';
        end if;
    elsif (new.id, new.restaurant_id, new.product_id, new.media_type, new.original_path, new.byte_size, new.status, new.optimized_path)
        is distinct from (old.id, old.restaurant_id, old.product_id, old.media_type, old.original_path, old.byte_size, old.status, old.optimized_path) then
        raise exception 'Somente o processamento de mídia pode alterar os dados do arquivo.' using errcode = '42501';
    end if;
    return new;
end;
$$;

create trigger protect_media_processing_fields before insert or update on public.product_media
for each row execute function private.protect_media_processing_fields();
revoke all on function private.protect_media_processing_fields() from public, anon, authenticated;
