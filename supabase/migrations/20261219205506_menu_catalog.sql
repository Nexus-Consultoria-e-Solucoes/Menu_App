create type public.publication_status as enum ('draft', 'published');
create type public.product_availability as enum ('available', 'unavailable_hidden', 'unavailable_visible');
create type public.media_type as enum ('photo', 'video');
create type public.media_processing_status as enum ('pending', 'ready', 'failed');

create table public.restaurant_unit_slug_history (
    restaurant_id uuid not null,
    unit_id uuid not null,
    slug text not null,
    primary key (restaurant_id, slug),
    foreign key (unit_id, restaurant_id) references public.restaurant_units (id, restaurant_id) on delete restrict
);

create index restaurant_unit_slug_history_unit_id_idx on public.restaurant_unit_slug_history (unit_id);

insert into public.restaurant_unit_slug_history (restaurant_id, unit_id, slug)
select restaurant_id, id, slug from public.restaurant_units;

create or replace function private.protect_unit_fields()
returns trigger
language plpgsql set search_path = ''
as $$
begin
    if new.id is distinct from old.id or new.restaurant_id is distinct from old.restaurant_id then
        raise exception 'O identificador e o vínculo da unidade são imutáveis.' using errcode = '42501';
    end if;
    if (select auth.uid()) is not null and not private.is_super_admin()
        and new.status is distinct from old.status then
        raise exception 'Somente o super admin pode alterar a situação da unidade.' using errcode = '42501';
    end if;
    return new;
end;
$$;

create table public.menus (
    id uuid primary key default gen_random_uuid(),
    restaurant_id uuid not null references public.restaurants (id) on delete restrict,
    slug text not null check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    name text not null check (length(btrim(name)) > 0),
    description text,
    publication_status public.publication_status not null default 'draft',
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (restaurant_id, slug),
    unique (id, restaurant_id)
);

create table public.menu_slug_history (
    restaurant_id uuid not null,
    menu_id uuid not null,
    slug text not null,
    primary key (restaurant_id, slug),
    foreign key (menu_id, restaurant_id) references public.menus (id, restaurant_id) on delete restrict
);

create index menu_slug_history_menu_id_idx on public.menu_slug_history (menu_id);

create table public.menu_hours (
    id uuid primary key default gen_random_uuid(),
    restaurant_id uuid not null,
    menu_id uuid not null,
    day_of_week smallint not null check (day_of_week between 0 and 6),
    opens_at time not null,
    closes_at time not null,
    foreign key (menu_id, restaurant_id) references public.menus (id, restaurant_id) on delete cascade,
    unique (menu_id, day_of_week, opens_at, closes_at)
);

create table public.unit_menus (
    restaurant_id uuid not null,
    unit_id uuid not null,
    menu_id uuid not null,
    sort_order integer not null default 0,
    primary key (unit_id, menu_id),
    unique (unit_id, menu_id, restaurant_id),
    foreign key (unit_id, restaurant_id) references public.restaurant_units (id, restaurant_id) on delete cascade,
    foreign key (menu_id, restaurant_id) references public.menus (id, restaurant_id) on delete cascade
);

create index unit_menus_menu_id_idx on public.unit_menus (menu_id);

create table public.menu_categories (
    id uuid primary key default gen_random_uuid(),
    restaurant_id uuid not null,
    menu_id uuid not null,
    parent_id uuid,
    slug text not null check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    name text not null check (length(btrim(name)) > 0),
    sort_order integer not null default 0,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (menu_id, slug),
    unique (id, menu_id, restaurant_id),
    foreign key (menu_id, restaurant_id) references public.menus (id, restaurant_id) on delete cascade,
    foreign key (parent_id, menu_id, restaurant_id) references public.menu_categories (id, menu_id, restaurant_id) on delete restrict,
    check (parent_id is distinct from id)
);

create index menu_categories_parent_idx on public.menu_categories (parent_id, menu_id);

create table public.menu_category_slug_history (
    restaurant_id uuid not null,
    menu_id uuid not null,
    category_id uuid not null,
    slug text not null,
    primary key (menu_id, slug),
    foreign key (category_id, menu_id, restaurant_id) references public.menu_categories (id, menu_id, restaurant_id) on delete restrict
);

create index menu_category_slug_history_category_id_idx on public.menu_category_slug_history (category_id);

create table public.products (
    id uuid primary key default gen_random_uuid(),
    restaurant_id uuid not null references public.restaurants (id) on delete restrict,
    slug text not null check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    name text not null default '',
    description text not null default '',
    has_prices boolean not null default false,
    publication_status public.publication_status not null default 'draft',
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (restaurant_id, slug),
    unique (id, restaurant_id)
);

create table public.product_slug_history (
    restaurant_id uuid not null,
    product_id uuid not null,
    slug text not null,
    primary key (restaurant_id, slug),
    foreign key (product_id, restaurant_id) references public.products (id, restaurant_id) on delete restrict
);

create index product_slug_history_product_id_idx on public.product_slug_history (product_id);
create index products_publication_restaurant_idx on public.products (restaurant_id, publication_status);

create table public.menu_products (
    restaurant_id uuid not null,
    menu_id uuid not null,
    product_id uuid not null,
    sort_order integer not null default 0,
    primary key (menu_id, product_id),
    unique (menu_id, product_id, restaurant_id),
    foreign key (menu_id, restaurant_id) references public.menus (id, restaurant_id) on delete cascade,
    foreign key (product_id, restaurant_id) references public.products (id, restaurant_id) on delete cascade
);

create index menu_products_product_id_idx on public.menu_products (product_id);

create table public.menu_category_products (
    restaurant_id uuid not null,
    menu_id uuid not null,
    category_id uuid not null,
    product_id uuid not null,
    sort_order integer not null default 0,
    primary key (category_id, product_id),
    foreign key (category_id, menu_id, restaurant_id) references public.menu_categories (id, menu_id, restaurant_id) on delete cascade,
    foreign key (menu_id, product_id, restaurant_id) references public.menu_products (menu_id, product_id, restaurant_id) on delete cascade
);

create index menu_category_products_product_id_idx on public.menu_category_products (product_id);

create table public.product_variants (
    id uuid primary key default gen_random_uuid(),
    restaurant_id uuid not null,
    product_id uuid not null,
    name text not null check (length(btrim(name)) > 0),
    sort_order integer not null default 0,
    unique (id, product_id, restaurant_id),
    foreign key (product_id, restaurant_id) references public.products (id, restaurant_id) on delete cascade
);

create index product_variants_product_id_idx on public.product_variants (product_id);

create table public.product_prices (
    id uuid primary key default gen_random_uuid(),
    restaurant_id uuid not null,
    product_id uuid not null,
    variant_id uuid,
    menu_id uuid,
    unit_id uuid,
    amount_minor bigint not null check (amount_minor >= 0),
    currency text not null default 'BRL' check (currency = 'BRL'),
    unique nulls not distinct (product_id, variant_id, menu_id, unit_id),
    foreign key (product_id, restaurant_id) references public.products (id, restaurant_id) on delete cascade,
    foreign key (variant_id, product_id, restaurant_id) references public.product_variants (id, product_id, restaurant_id) on delete cascade,
    foreign key (menu_id, product_id, restaurant_id) references public.menu_products (menu_id, product_id, restaurant_id) on delete cascade,
    foreign key (unit_id, menu_id, restaurant_id) references public.unit_menus (unit_id, menu_id, restaurant_id) on delete cascade,
    check (unit_id is null or menu_id is not null)
);

create index product_prices_context_idx on public.product_prices (unit_id, menu_id, product_id);
create index product_prices_variant_idx on public.product_prices (variant_id);

create table public.unit_menu_product_availability (
    restaurant_id uuid not null,
    unit_id uuid not null,
    menu_id uuid not null,
    product_id uuid not null,
    availability public.product_availability not null,
    primary key (unit_id, menu_id, product_id),
    foreign key (unit_id, menu_id, restaurant_id) references public.unit_menus (unit_id, menu_id, restaurant_id) on delete cascade,
    foreign key (menu_id, product_id, restaurant_id) references public.menu_products (menu_id, product_id, restaurant_id) on delete cascade
);

create index unit_menu_product_availability_product_idx on public.unit_menu_product_availability (product_id);

create table public.product_dietary_characteristics (
    restaurant_id uuid not null,
    product_id uuid not null,
    dietary_characteristic_id uuid not null references public.dietary_characteristics (id) on delete restrict,
    primary key (product_id, dietary_characteristic_id),
    foreign key (product_id, restaurant_id) references public.products (id, restaurant_id) on delete cascade
);

create index product_dietary_characteristics_type_idx on public.product_dietary_characteristics (dietary_characteristic_id);

create table public.product_media (
    id uuid primary key default gen_random_uuid(),
    restaurant_id uuid not null,
    product_id uuid not null,
    media_type public.media_type not null,
    status public.media_processing_status not null default 'pending',
    original_path text not null unique,
    optimized_path text unique,
    byte_size bigint not null check (byte_size > 0),
    alt_text text,
    sort_order integer not null default 0,
    is_cover boolean not null default false,
    created_at timestamptz not null default now(),
    foreign key (product_id, restaurant_id) references public.products (id, restaurant_id) on delete cascade,
    check (status <> 'ready' or optimized_path is not null)
);

create unique index product_media_one_cover_idx on public.product_media (product_id) where is_cover;
create index product_media_product_id_idx on public.product_media (product_id);

create function private.register_catalog_slug()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
    if tg_op = 'UPDATE' and new.slug is not distinct from old.slug then
        return new;
    end if;
    case tg_table_name
        when 'restaurant_units' then
            insert into public.restaurant_unit_slug_history (restaurant_id, unit_id, slug)
            values (new.restaurant_id, new.id, new.slug);
        when 'menus' then
            insert into public.menu_slug_history (restaurant_id, menu_id, slug)
            values (new.restaurant_id, new.id, new.slug);
        when 'menu_categories' then
            insert into public.menu_category_slug_history (restaurant_id, menu_id, category_id, slug)
            values (new.restaurant_id, new.menu_id, new.id, new.slug);
        when 'products' then
            insert into public.product_slug_history (restaurant_id, product_id, slug)
            values (new.restaurant_id, new.id, new.slug);
    end case;
    return new;
end;
$$;

create trigger register_unit_slug after insert or update of slug on public.restaurant_units
for each row execute function private.register_catalog_slug();
create trigger register_menu_slug after insert or update of slug on public.menus
for each row execute function private.register_catalog_slug();
create trigger register_category_slug after insert or update of slug on public.menu_categories
for each row execute function private.register_catalog_slug();
create trigger register_product_slug after insert or update of slug on public.products
for each row execute function private.register_catalog_slug();

create trigger menus_updated_at before update on public.menus
for each row execute function private.set_updated_at();
create trigger categories_updated_at before update on public.menu_categories
for each row execute function private.set_updated_at();
create trigger products_updated_at before update on public.products
for each row execute function private.set_updated_at();

create function private.validate_category_tree()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
    parent_depth integer := 0;
    subtree_depth integer := 1;
    contains_self boolean := false;
begin
    if tg_op = 'UPDATE' and (new.id, new.menu_id, new.restaurant_id) is distinct from (old.id, old.menu_id, old.restaurant_id) then
        raise exception 'O vínculo da categoria com o cardápio é imutável.' using errcode = '23514';
    end if;

    perform pg_advisory_xact_lock(hashtextextended(new.menu_id::text, 0));

    if new.parent_id is not null then
        with recursive ancestors as (
            select id, parent_id, 1 as depth
            from public.menu_categories where id = new.parent_id and menu_id = new.menu_id
            union all
            select category.id, category.parent_id, ancestors.depth + 1
            from public.menu_categories as category
            join ancestors on category.id = ancestors.parent_id
            where ancestors.depth <= 3
        )
        select coalesce(max(depth), 0), coalesce(bool_or(id = new.id), false)
        into parent_depth, contains_self from ancestors;

        if contains_self or new.parent_id = new.id then
            raise exception 'Uma categoria não pode ser descendente de si mesma.' using errcode = '23514';
        end if;
    end if;

    if tg_op = 'UPDATE' then
        with recursive subtree as (
            select id, 1 as depth from public.menu_categories where id = old.id
            union all
            select category.id, subtree.depth + 1
            from public.menu_categories as category join subtree on category.parent_id = subtree.id
            where subtree.depth <= 3
        )
        select coalesce(max(depth), 1) into subtree_depth from subtree;
    end if;

    if parent_depth + subtree_depth > 3 then
        raise exception 'A árvore de categorias admite até três níveis.' using errcode = '23514';
    end if;
    return new;
end;
$$;

create trigger validate_category_tree before insert or update on public.menu_categories
for each row execute function private.validate_category_tree();

create function private.check_media_limits()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
    limits public.platform_media_limits%rowtype;
    media_count integer;
begin
    if tg_op = 'UPDATE' and (new.product_id, new.restaurant_id, new.media_type, new.byte_size) is not distinct from (old.product_id, old.restaurant_id, old.media_type, old.byte_size) then
        return new;
    end if;

    perform pg_advisory_xact_lock(hashtextextended(new.product_id::text, 1));
    select * into strict limits from public.platform_media_limits;
    select count(*) into media_count from public.product_media
    where product_id = new.product_id and media_type = new.media_type and id <> new.id;

    if new.media_type = 'photo' and (media_count >= limits.max_photos_per_product or new.byte_size > limits.max_photo_bytes) then
        raise exception 'O limite de quantidade ou tamanho de fotos foi atingido.' using errcode = '23514';
    end if;
    if new.media_type = 'video' and (media_count >= limits.max_videos_per_product or new.byte_size > limits.max_video_bytes) then
        raise exception 'O limite de quantidade ou tamanho de vídeos foi atingido.' using errcode = '23514';
    end if;
    return new;
end;
$$;

create trigger enforce_product_media_limits before insert or update on public.product_media
for each row execute function private.check_media_limits();

create function private.require_product_prices_enabled()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
    prices_enabled boolean;
begin
    select has_prices into prices_enabled from public.products
    where id = new.product_id and restaurant_id = new.restaurant_id
    for share;

    if prices_enabled is distinct from true then
        raise exception 'A marca escolheu não informar preços para este produto.' using errcode = '23514';
    end if;
    return new;
end;
$$;

create trigger require_product_prices_enabled before insert or update on public.product_prices
for each row execute function private.require_product_prices_enabled();

create function private.clear_product_prices()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
    delete from public.product_prices where product_id = new.id;
    return new;
end;
$$;

create trigger clear_product_prices_after_omission after update of has_prices on public.products
for each row when (old.has_prices and not new.has_prices)
execute function private.clear_product_prices();

create function private.assert_published_product(target_product uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
    product public.products%rowtype;
begin
    select * into product from public.products where id = target_product;
    if not found or product.publication_status <> 'published' then
        return;
    end if;

    if length(btrim(product.name)) = 0 or length(btrim(product.description)) = 0
        or not exists (select 1 from public.menu_category_products where product_id = target_product)
        or not exists (select 1 from public.product_media where product_id = target_product and status = 'ready') then
        raise exception 'Um produto publicado exige nome, descrição, categoria e mídia pronta.' using errcode = '23514';
    end if;

    if product.has_prices and (
        not exists (select 1 from public.product_prices where product_id = target_product and variant_id is null and menu_id is null and unit_id is null)
        or exists (
            select 1 from public.product_variants as variant
            where variant.product_id = target_product and not exists (
                select 1 from public.product_prices as price
                where price.product_id = target_product and price.variant_id = variant.id and price.menu_id is null and price.unit_id is null
            )
        )
    ) then
        raise exception 'Informe o preço base do produto e de todas as suas variações.' using errcode = '23514';
    end if;
end;
$$;

create function private.enforce_published_product()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
    if tg_table_name = 'products' then
        if tg_op <> 'DELETE' then perform private.assert_published_product(new.id); end if;
    else
        if tg_op <> 'DELETE' then perform private.assert_published_product(new.product_id); end if;
        if tg_op <> 'INSERT' then perform private.assert_published_product(old.product_id); end if;
    end if;
    return null;
end;
$$;

create constraint trigger published_product_required_data after insert or update on public.products
deferrable initially deferred for each row execute function private.enforce_published_product();
create constraint trigger published_product_category_data after insert or update or delete on public.menu_category_products
deferrable initially deferred for each row execute function private.enforce_published_product();
create constraint trigger published_product_variant_data after insert or update or delete on public.product_variants
deferrable initially deferred for each row execute function private.enforce_published_product();
create constraint trigger published_product_price_data after insert or update or delete on public.product_prices
deferrable initially deferred for each row execute function private.enforce_published_product();
create constraint trigger published_product_media_data after insert or update or delete on public.product_media
deferrable initially deferred for each row execute function private.enforce_published_product();

revoke all on function private.register_catalog_slug(), private.validate_category_tree(), private.check_media_limits(),
    private.require_product_prices_enabled(), private.clear_product_prices(),
    private.assert_published_product(uuid), private.enforce_published_product() from public, anon, authenticated;

-- All catalog data is tenant-scoped. Public requests only receive filtered data from server-side queries.
alter table public.restaurant_unit_slug_history enable row level security;
alter table public.menus enable row level security;
alter table public.menu_slug_history enable row level security;
alter table public.menu_hours enable row level security;
alter table public.unit_menus enable row level security;
alter table public.menu_categories enable row level security;
alter table public.menu_category_slug_history enable row level security;
alter table public.products enable row level security;
alter table public.product_slug_history enable row level security;
alter table public.menu_products enable row level security;
alter table public.menu_category_products enable row level security;
alter table public.product_variants enable row level security;
alter table public.product_prices enable row level security;
alter table public.unit_menu_product_availability enable row level security;
alter table public.product_dietary_characteristics enable row level security;
alter table public.product_media enable row level security;

revoke all on public.restaurant_unit_slug_history, public.menus, public.menu_slug_history, public.menu_hours,
    public.unit_menus, public.menu_categories, public.menu_category_slug_history, public.products, public.product_slug_history,
    public.menu_products, public.menu_category_products, public.product_variants, public.product_prices,
    public.unit_menu_product_availability, public.product_dietary_characteristics, public.product_media from anon, authenticated;

grant select on public.restaurant_unit_slug_history, public.menu_slug_history, public.menu_category_slug_history,
    public.product_slug_history to authenticated;
grant select, insert, update on public.menus, public.menu_categories, public.products to authenticated;
grant select, insert, update, delete on public.menu_hours, public.unit_menus, public.menu_products,
    public.menu_category_products, public.product_variants, public.product_prices, public.unit_menu_product_availability,
    public.product_dietary_characteristics, public.product_media to authenticated;
grant all on public.restaurant_unit_slug_history, public.menus, public.menu_slug_history, public.menu_hours,
    public.unit_menus, public.menu_categories, public.menu_category_slug_history, public.products, public.product_slug_history,
    public.menu_products, public.menu_category_products, public.product_variants, public.product_prices,
    public.unit_menu_product_availability, public.product_dietary_characteristics, public.product_media to service_role;

create policy unit_slug_history_read on public.restaurant_unit_slug_history for select to authenticated using (private.can_manage_unit(unit_id));

create policy menus_read on public.menus for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy menus_manage on public.menus for all to authenticated using (private.can_manage_shared_content(restaurant_id)) with check (private.can_manage_shared_content(restaurant_id));
create policy menu_slug_history_read on public.menu_slug_history for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));

create policy menu_hours_read on public.menu_hours for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy menu_hours_manage on public.menu_hours for all to authenticated using (private.can_manage_shared_content(restaurant_id)) with check (private.can_manage_shared_content(restaurant_id));
create policy unit_menus_scope on public.unit_menus for all to authenticated using (private.can_manage_unit(unit_id)) with check (private.can_manage_unit(unit_id));

create policy categories_read on public.menu_categories for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy categories_manage on public.menu_categories for all to authenticated using (private.can_manage_shared_content(restaurant_id)) with check (private.can_manage_shared_content(restaurant_id));
create policy category_slug_history_read on public.menu_category_slug_history for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));

create policy products_read on public.products for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy products_manage on public.products for all to authenticated using (private.can_manage_shared_content(restaurant_id)) with check (private.can_manage_shared_content(restaurant_id));
create policy product_slug_history_read on public.product_slug_history for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));

create policy menu_products_read on public.menu_products for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy menu_products_manage on public.menu_products for all to authenticated using (private.can_manage_shared_content(restaurant_id)) with check (private.can_manage_shared_content(restaurant_id));
create policy category_products_read on public.menu_category_products for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy category_products_manage on public.menu_category_products for all to authenticated using (private.can_manage_shared_content(restaurant_id)) with check (private.can_manage_shared_content(restaurant_id));

create policy variants_read on public.product_variants for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy variants_manage on public.product_variants for all to authenticated using (private.can_manage_shared_content(restaurant_id)) with check (private.can_manage_shared_content(restaurant_id));

create policy prices_read on public.product_prices for select to authenticated using (
    (unit_id is null and ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id)))
    or (unit_id is not null and private.can_manage_unit(unit_id))
);
create policy prices_manage on public.product_prices for all to authenticated using (
    (unit_id is null and private.can_manage_shared_content(restaurant_id)) or (unit_id is not null and private.can_manage_unit(unit_id))
) with check (
    (unit_id is null and private.can_manage_shared_content(restaurant_id)) or (unit_id is not null and private.can_manage_unit(unit_id))
);

create policy product_availability_scope on public.unit_menu_product_availability for all to authenticated using (private.can_manage_unit(unit_id)) with check (private.can_manage_unit(unit_id));

create policy dietary_product_read on public.product_dietary_characteristics for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy dietary_product_manage on public.product_dietary_characteristics for all to authenticated using (private.can_manage_shared_content(restaurant_id)) with check (private.can_manage_shared_content(restaurant_id));
create policy product_media_read on public.product_media for select to authenticated using ((select private.is_super_admin()) or private.is_brand_admin(restaurant_id));
create policy product_media_manage on public.product_media for all to authenticated using (private.can_manage_shared_content(restaurant_id)) with check (private.can_manage_shared_content(restaurant_id));
