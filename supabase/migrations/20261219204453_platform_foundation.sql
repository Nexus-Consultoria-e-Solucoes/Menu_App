create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated, service_role;

create type public.app_role as enum ('customer', 'admin', 'super_admin');
create type public.restaurant_status as enum ('inactive', 'active', 'suspended');

create table public.profiles (
    id uuid primary key references auth.users (id) on delete cascade,
    role public.app_role not null default 'customer',
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create table public.restaurants (
    id uuid primary key default gen_random_uuid(),
    slug text not null unique check (
        slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'
        and slug not in ('admin', 'super-admin', 'api', 'auth', 'login', 'conta', 'media')
    ),
    name text not null check (length(btrim(name)) > 0),
    description text,
    logo_path text,
    cover_path text,
    contacts jsonb not null default '{}'::jsonb check (jsonb_typeof(contacts) = 'object'),
    social_links jsonb not null default '{}'::jsonb check (jsonb_typeof(social_links) = 'object'),
    theme jsonb not null default '{}'::jsonb check (jsonb_typeof(theme) = 'object'),
    status public.restaurant_status not null default 'inactive',
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create table public.restaurant_slug_history (
    slug text primary key,
    restaurant_id uuid not null references public.restaurants (id) on delete restrict,
    created_at timestamptz not null default now()
);

create index restaurant_slug_history_restaurant_id_idx on public.restaurant_slug_history (restaurant_id);
create index restaurants_status_name_idx on public.restaurants (status, name);

create table public.restaurant_units (
    id uuid primary key default gen_random_uuid(),
    restaurant_id uuid not null references public.restaurants (id) on delete restrict,
    slug text not null check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    name text not null check (length(btrim(name)) > 0),
    address_line text,
    address_complement text,
    district text,
    city text,
    state text,
    postal_code text,
    latitude numeric(9, 6) check (latitude between -90 and 90),
    longitude numeric(9, 6) check (longitude between -180 and 180),
    time_zone text,
    contacts jsonb not null default '{}'::jsonb check (jsonb_typeof(contacts) = 'object'),
    status public.restaurant_status not null default 'inactive',
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (restaurant_id, slug),
    unique (id, restaurant_id),
    check ((latitude is null) = (longitude is null))
);

create index restaurant_units_restaurant_id_idx on public.restaurant_units (restaurant_id);
create index restaurant_units_status_city_idx on public.restaurant_units (status, city);

create table public.restaurant_unit_hours (
    id uuid primary key default gen_random_uuid(),
    restaurant_id uuid not null,
    unit_id uuid not null,
    day_of_week smallint not null check (day_of_week between 0 and 6),
    opens_at time not null,
    closes_at time not null,
    foreign key (unit_id, restaurant_id) references public.restaurant_units (id, restaurant_id) on delete cascade,
    unique (unit_id, day_of_week, opens_at, closes_at)
);

create table public.restaurant_admins (
    user_id uuid primary key references public.profiles (id) on delete cascade,
    restaurant_id uuid not null references public.restaurants (id) on delete restrict,
    manage_shared_content boolean not null default false,
    created_at timestamptz not null default now(),
    unique (user_id, restaurant_id)
);

create index restaurant_admins_restaurant_id_idx on public.restaurant_admins (restaurant_id);

create table public.restaurant_admin_units (
    user_id uuid not null,
    restaurant_id uuid not null,
    unit_id uuid not null,
    created_at timestamptz not null default now(),
    primary key (user_id, unit_id),
    foreign key (user_id, restaurant_id) references public.restaurant_admins (user_id, restaurant_id) on delete cascade,
    foreign key (unit_id, restaurant_id) references public.restaurant_units (id, restaurant_id) on delete cascade
);

create index restaurant_admin_units_unit_id_idx on public.restaurant_admin_units (unit_id);

create table public.features (
    key text primary key check (key ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    name text not null check (length(btrim(name)) > 0),
    is_paid boolean not null
);

create table public.restaurant_features (
    restaurant_id uuid not null references public.restaurants (id) on delete cascade,
    feature_key text not null references public.features (key) on delete restrict,
    enabled boolean not null,
    updated_at timestamptz not null default now(),
    primary key (restaurant_id, feature_key),
    check (feature_key <> 'menu' or enabled)
);

create index restaurant_features_feature_key_idx on public.restaurant_features (feature_key);

create table public.cuisine_types (
    id uuid primary key default gen_random_uuid(),
    slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    name text not null check (length(btrim(name)) > 0),
    active boolean not null default true
);

create table public.dietary_characteristics (
    id uuid primary key default gen_random_uuid(),
    slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    name text not null check (length(btrim(name)) > 0),
    active boolean not null default true
);

create table public.restaurant_cuisines (
    restaurant_id uuid not null references public.restaurants (id) on delete cascade,
    cuisine_type_id uuid not null references public.cuisine_types (id) on delete restrict,
    primary key (restaurant_id, cuisine_type_id)
);

create index restaurant_cuisines_type_id_idx on public.restaurant_cuisines (cuisine_type_id);

create table public.platform_media_limits (
    singleton boolean primary key default true check (singleton),
    max_photos_per_product integer not null check (max_photos_per_product >= 0),
    max_photo_bytes bigint not null check (max_photo_bytes > 0),
    max_videos_per_product integer not null check (max_videos_per_product between 0 and 1),
    max_video_bytes bigint not null check (max_video_bytes > 0),
    updated_at timestamptz not null default now()
);

insert into public.features (key, name, is_paid) values ('menu', 'Cardápio', false);

insert into public.platform_media_limits (
    max_photos_per_product, max_photo_bytes, max_videos_per_product, max_video_bytes
) values (8, 5000000, 1, 50000000);

create function private.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
begin
    insert into public.profiles (id) values (new.id);
    return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function private.handle_new_user();

insert into public.profiles (id)
select id from auth.users
on conflict (id) do nothing;

create function private.is_super_admin()
returns boolean
language sql stable security definer set search_path = ''
as $$
    select exists (
        select 1 from public.profiles
        where id = (select auth.uid()) and role = 'super_admin'
    );
$$;

create function private.is_brand_admin(target_restaurant uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
    select exists (
        select 1 from public.restaurant_admins as admin
        join public.profiles as profile on profile.id = admin.user_id
        where admin.user_id = (select auth.uid())
          and admin.restaurant_id = target_restaurant
          and profile.role = 'admin'
    );
$$;

create function private.can_manage_shared_content(target_restaurant uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
    select private.is_super_admin() or exists (
        select 1 from public.restaurant_admins as admin
        join public.profiles as profile on profile.id = admin.user_id
        join public.restaurants as restaurant on restaurant.id = admin.restaurant_id
        where admin.user_id = (select auth.uid())
          and admin.restaurant_id = target_restaurant
          and admin.manage_shared_content
          and profile.role = 'admin'
          and restaurant.status = 'active'
    );
$$;

create function private.can_manage_unit(target_unit uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
    select private.is_super_admin() or exists (
        select 1 from public.restaurant_admin_units as access
        join public.restaurant_admins as admin
          on admin.user_id = access.user_id and admin.restaurant_id = access.restaurant_id
        join public.profiles as profile on profile.id = admin.user_id
        join public.restaurants as restaurant on restaurant.id = admin.restaurant_id
        where access.user_id = (select auth.uid())
          and access.unit_id = target_unit
          and profile.role = 'admin'
          and restaurant.status = 'active'
    );
$$;

create function private.set_updated_at()
returns trigger
language plpgsql set search_path = ''
as $$
begin
    new.updated_at = now();
    return new;
end;
$$;

create trigger profiles_updated_at before update on public.profiles
for each row execute function private.set_updated_at();
create trigger restaurants_updated_at before update on public.restaurants
for each row execute function private.set_updated_at();
create trigger restaurant_units_updated_at before update on public.restaurant_units
for each row execute function private.set_updated_at();
create trigger restaurant_features_updated_at before update on public.restaurant_features
for each row execute function private.set_updated_at();
create trigger platform_media_limits_updated_at before update on public.platform_media_limits
for each row execute function private.set_updated_at();

create function private.register_restaurant_slug()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
    if tg_op = 'INSERT' then
        insert into public.restaurant_slug_history (slug, restaurant_id) values (new.slug, new.id);
        insert into public.restaurant_features (restaurant_id, feature_key, enabled)
        values (new.id, 'menu', true);
    elsif new.slug is distinct from old.slug then
        insert into public.restaurant_slug_history (slug, restaurant_id) values (new.slug, new.id);
    end if;
    return new;
end;
$$;

create trigger restaurant_slug_and_feature
after insert or update of slug on public.restaurants
for each row execute function private.register_restaurant_slug();

create function private.protect_restaurant_fields()
returns trigger
language plpgsql set search_path = ''
as $$
begin
    if new.id is distinct from old.id then
        raise exception 'O identificador da marca é imutável.' using errcode = '42501';
    end if;
    if (select auth.uid()) is not null and not private.is_super_admin()
        and (new.slug is distinct from old.slug or new.status is distinct from old.status) then
        raise exception 'Somente o super admin pode alterar o slug ou a situação da marca.' using errcode = '42501';
    end if;
    return new;
end;
$$;

create function private.protect_unit_fields()
returns trigger
language plpgsql set search_path = ''
as $$
begin
    if new.id is distinct from old.id or new.restaurant_id is distinct from old.restaurant_id then
        raise exception 'O identificador e o vínculo da unidade são imutáveis.' using errcode = '42501';
    end if;
    if (select auth.uid()) is not null and not private.is_super_admin()
        and (new.status is distinct from old.status or new.slug is distinct from old.slug) then
        raise exception 'Somente o super admin pode alterar a situação ou o slug da unidade.' using errcode = '42501';
    end if;
    return new;
end;
$$;

create trigger protect_restaurant before update on public.restaurants
for each row execute function private.protect_restaurant_fields();
create trigger protect_unit before update on public.restaurant_units
for each row execute function private.protect_unit_fields();

revoke all on all functions in schema private from public, anon, authenticated;
grant execute on function private.is_super_admin() to authenticated, service_role;
grant execute on function private.is_brand_admin(uuid) to authenticated, service_role;
grant execute on function private.can_manage_shared_content(uuid) to authenticated, service_role;
grant execute on function private.can_manage_unit(uuid) to authenticated, service_role;

-- Public browsing is served by the application. Direct API access is restricted to administrative scopes.
alter table public.profiles enable row level security;
alter table public.restaurants enable row level security;
alter table public.restaurant_slug_history enable row level security;
alter table public.restaurant_units enable row level security;
alter table public.restaurant_unit_hours enable row level security;
alter table public.restaurant_admins enable row level security;
alter table public.restaurant_admin_units enable row level security;
alter table public.features enable row level security;
alter table public.restaurant_features enable row level security;
alter table public.cuisine_types enable row level security;
alter table public.dietary_characteristics enable row level security;
alter table public.restaurant_cuisines enable row level security;
alter table public.platform_media_limits enable row level security;

revoke all on public.profiles, public.restaurants, public.restaurant_slug_history,
    public.restaurant_units, public.restaurant_unit_hours, public.restaurant_admins,
    public.restaurant_admin_units, public.features, public.restaurant_features,
    public.cuisine_types, public.dietary_characteristics, public.restaurant_cuisines,
    public.platform_media_limits from anon, authenticated;

grant select, update on public.profiles to authenticated;
grant select, insert, update on public.restaurants, public.restaurant_units to authenticated;
grant select on public.restaurant_slug_history, public.features to authenticated;
grant select, insert, update, delete on public.restaurant_unit_hours,
    public.restaurant_admins, public.restaurant_admin_units, public.restaurant_cuisines to authenticated;
grant select, insert, update on public.restaurant_features, public.cuisine_types, public.dietary_characteristics to authenticated;
grant select, update on public.platform_media_limits to authenticated;
grant all on public.profiles, public.restaurants, public.restaurant_slug_history,
    public.restaurant_units, public.restaurant_unit_hours, public.restaurant_admins,
    public.restaurant_admin_units, public.features, public.restaurant_features,
    public.cuisine_types, public.dietary_characteristics, public.restaurant_cuisines,
    public.platform_media_limits to service_role;

create policy profiles_read on public.profiles for select to authenticated
using (id = (select auth.uid()) or (select private.is_super_admin()));
create policy profiles_super_admin_update on public.profiles for update to authenticated
using ((select private.is_super_admin())) with check ((select private.is_super_admin()));

create policy restaurants_read on public.restaurants for select to authenticated
using ((select private.is_super_admin()) or private.is_brand_admin(id));
create policy restaurants_create on public.restaurants for insert to authenticated
with check ((select private.is_super_admin()));
create policy restaurants_update on public.restaurants for update to authenticated
using (private.can_manage_shared_content(id)) with check (private.can_manage_shared_content(id));

create policy slug_history_read on public.restaurant_slug_history for select to authenticated
using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));

create policy units_read on public.restaurant_units for select to authenticated
using (private.can_manage_unit(id));
create policy units_create on public.restaurant_units for insert to authenticated
with check ((select private.is_super_admin()));
create policy units_update on public.restaurant_units for update to authenticated
using (private.can_manage_unit(id)) with check (private.can_manage_unit(id));

create policy unit_hours_scope on public.restaurant_unit_hours for all to authenticated
using (private.can_manage_unit(unit_id)) with check (private.can_manage_unit(unit_id));

create policy admins_read on public.restaurant_admins for select to authenticated
using ((select private.is_super_admin()) or user_id = (select auth.uid()));
create policy admins_super_admin on public.restaurant_admins for all to authenticated
using ((select private.is_super_admin())) with check ((select private.is_super_admin()));

create policy admin_units_read on public.restaurant_admin_units for select to authenticated
using ((select private.is_super_admin()) or user_id = (select auth.uid()));
create policy admin_units_super_admin on public.restaurant_admin_units for all to authenticated
using ((select private.is_super_admin())) with check ((select private.is_super_admin()));

create policy features_read on public.features for select to authenticated
using ((select private.is_super_admin()) or exists (
    select 1 from public.restaurant_admins where user_id = (select auth.uid())
));

create policy restaurant_features_read on public.restaurant_features for select to authenticated
using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy restaurant_features_manage on public.restaurant_features for all to authenticated
using ((select private.is_super_admin())) with check ((select private.is_super_admin()));

create policy cuisine_types_read on public.cuisine_types for select to authenticated
using ((select private.is_super_admin()) or active);
create policy cuisine_types_manage on public.cuisine_types for all to authenticated
using ((select private.is_super_admin())) with check ((select private.is_super_admin()));
create policy dietary_characteristics_read on public.dietary_characteristics for select to authenticated
using ((select private.is_super_admin()) or active);
create policy dietary_characteristics_manage on public.dietary_characteristics for all to authenticated
using ((select private.is_super_admin())) with check ((select private.is_super_admin()));

create policy restaurant_cuisines_read on public.restaurant_cuisines for select to authenticated
using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy restaurant_cuisines_manage on public.restaurant_cuisines for all to authenticated
using (private.can_manage_shared_content(restaurant_id)) with check (private.can_manage_shared_content(restaurant_id));

create policy media_limits_read on public.platform_media_limits for select to authenticated
using ((select private.is_super_admin()) or exists (
    select 1 from public.restaurant_admins where user_id = (select auth.uid())
));
create policy media_limits_manage on public.platform_media_limits for update to authenticated
using ((select private.is_super_admin())) with check ((select private.is_super_admin()));
