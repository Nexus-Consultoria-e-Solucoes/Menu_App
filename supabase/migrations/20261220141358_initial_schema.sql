SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


CREATE EXTENSION IF NOT EXISTS "pg_cron" WITH SCHEMA "pg_catalog";






CREATE SCHEMA IF NOT EXISTS "private";


ALTER SCHEMA "private" OWNER TO "postgres";





























CREATE TYPE "public"."analytics_device" AS ENUM (
    'desktop',
    'mobile',
    'tablet',
    'other'
);


ALTER TYPE "public"."analytics_device" OWNER TO "postgres";


CREATE TYPE "public"."analytics_event_type" AS ENUM (
    'access',
    'category_view',
    'product_view'
);


ALTER TYPE "public"."analytics_event_type" OWNER TO "postgres";


CREATE TYPE "public"."app_role" AS ENUM (
    'customer',
    'admin',
    'super_admin'
);


ALTER TYPE "public"."app_role" OWNER TO "postgres";


CREATE TYPE "public"."media_type" AS ENUM (
    'photo',
    'video'
);


ALTER TYPE "public"."media_type" OWNER TO "postgres";


CREATE TYPE "public"."product_availability" AS ENUM (
    'available',
    'unavailable_hidden',
    'unavailable_visible'
);


ALTER TYPE "public"."product_availability" OWNER TO "postgres";


CREATE TYPE "public"."publication_status" AS ENUM (
    'draft',
    'published'
);


ALTER TYPE "public"."publication_status" OWNER TO "postgres";


CREATE TYPE "public"."restaurant_status" AS ENUM (
    'inactive',
    'active',
    'suspended'
);


ALTER TYPE "public"."restaurant_status" OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."aggregate_analytics_duration"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
    update public.analytics_daily set duration_ms = duration_ms + coalesce(new.duration_ms, 0) - coalesce(old.duration_ms, 0),
        measured_count = measured_count + (new.duration_ms is not null)::integer - (old.duration_ms is not null)::integer
    where day = (old.occurred_at at time zone 'UTC')::date and restaurant_id = old.restaurant_id
        and unit_id is not distinct from old.unit_id and menu_id is not distinct from old.menu_id
        and category_id is not distinct from old.category_id and product_id is not distinct from old.product_id
        and event_type = old.event_type and device = old.device and referrer_host is not distinct from old.referrer_host;
    return new;
end;
$$;


ALTER FUNCTION "private"."aggregate_analytics_duration"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."aggregate_analytics_event"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
    insert into public.analytics_daily (day, restaurant_id, unit_id, menu_id, category_id, product_id, event_type, device, referrer_host,
        event_count, page_access_count, duration_ms, measured_count)
    values ((new.occurred_at at time zone 'UTC')::date, new.restaurant_id, new.unit_id, new.menu_id, new.category_id, new.product_id,
        new.event_type, new.device, new.referrer_host, 1, new.is_page_access::integer, coalesce(new.duration_ms, 0), (new.duration_ms is not null)::integer)
    on conflict (day, restaurant_id, unit_id, menu_id, category_id, product_id, event_type, device, referrer_host)
    do update set event_count = public.analytics_daily.event_count + 1,
        page_access_count = public.analytics_daily.page_access_count + excluded.page_access_count,
        duration_ms = public.analytics_daily.duration_ms + excluded.duration_ms,
        measured_count = public.analytics_daily.measured_count + excluded.measured_count;
    return new;
end;
$$;


ALTER FUNCTION "private"."aggregate_analytics_event"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."assert_published_menu"("target_menu" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
    if exists (select 1 from public.menus where id = target_menu and publication_status = 'published') and not exists (
        select 1 from public.menu_category_products link
        join public.menu_categories c on c.id = link.category_id and c.is_highlight
        join public.products p on p.id = link.product_id and p.publication_status = 'published'
        where link.menu_id = target_menu
    ) then raise exception 'O cardápio publicado precisa de pelo menos um produto publicado em Destaques.' using errcode = '23514'; end if;
end;
$$;


ALTER FUNCTION "private"."assert_published_menu"("target_menu" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."assert_published_product"("target_product" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare product public.products%rowtype;
begin
    select * into product from public.products where id = target_product;
    if not found or product.publication_status <> 'published' then return; end if;
    if length(btrim(product.name)) = 0 or length(btrim(product.description)) = 0
        or not exists (select 1 from public.product_media where product_id = target_product and is_cover) then
        raise exception 'Um produto publicado exige nome, descrição e uma mídia marcada como capa.' using errcode = '23514';
    end if;
    if product.has_prices and (
        not exists (select 1 from public.product_prices where product_id = target_product and variant_id is null and menu_id is null and unit_id is null)
        or exists (select 1 from public.product_variants v where v.product_id = target_product and not exists (
            select 1 from public.product_prices p where p.product_id = target_product and p.variant_id = v.id and p.menu_id is null and p.unit_id is null))
    ) then raise exception 'Informe o preço base do produto e de todas as suas variações.' using errcode = '23514'; end if;
end;
$$;


ALTER FUNCTION "private"."assert_published_product"("target_product" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."can_manage_shared_content"("target_restaurant" "uuid") RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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


ALTER FUNCTION "private"."can_manage_shared_content"("target_restaurant" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."can_manage_unit"("target_unit" "uuid") RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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


ALTER FUNCTION "private"."can_manage_unit"("target_unit" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."check_media_limits"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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


ALTER FUNCTION "private"."check_media_limits"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."clear_product_prices"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
    delete from public.product_prices where product_id = new.id;
    return new;
end;
$$;


ALTER FUNCTION "private"."clear_product_prices"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."create_menu_highlights"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin perform private.ensure_highlight_category(new.id, new.restaurant_id); return new; end;
$$;


ALTER FUNCTION "private"."create_menu_highlights"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."enforce_published_menu"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare affected uuid;
begin
    if tg_table_name = 'menus' then perform private.assert_published_menu(new.id);
    elsif tg_table_name = 'products' then
        for affected in select distinct l.menu_id from public.menu_category_products l
            join public.menu_categories c on c.id = l.category_id and c.is_highlight where l.product_id = new.id
        loop perform private.assert_published_menu(affected); end loop;
    else
        if tg_op <> 'DELETE' then perform private.assert_published_menu(new.menu_id); end if;
        if tg_op <> 'INSERT' then perform private.assert_published_menu(old.menu_id); end if;
    end if;
    return null;
end;
$$;


ALTER FUNCTION "private"."enforce_published_menu"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."enforce_published_product"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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


ALTER FUNCTION "private"."enforce_published_product"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."ensure_highlight_category"("target_menu" "uuid", "target_brand" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare candidate text := 'destaques'; suffix integer := 1;
begin
    if exists (select 1 from public.menu_categories where menu_id = target_menu and is_highlight) then return; end if;
    while exists (select 1 from public.menu_category_slug_history where menu_id = target_menu and slug = candidate) loop
        suffix := suffix + 1;
        candidate := 'destaques-' || suffix;
    end loop;
    insert into public.menu_categories (restaurant_id, menu_id, slug, name, is_highlight)
    values (target_brand, target_menu, candidate, 'Destaques', true);
end;
$$;


ALTER FUNCTION "private"."ensure_highlight_category"("target_menu" "uuid", "target_brand" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."handle_new_user"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
    insert into public.profiles (id) values (new.id);
    return new;
end;
$$;


ALTER FUNCTION "private"."handle_new_user"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."is_brand_admin"("target_restaurant" "uuid") RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
    select exists (
        select 1 from public.restaurant_admins as admin
        join public.profiles as profile on profile.id = admin.user_id
        where admin.user_id = (select auth.uid())
          and admin.restaurant_id = target_restaurant
          and profile.role = 'admin'
    );
$$;


ALTER FUNCTION "private"."is_brand_admin"("target_restaurant" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."is_registered_asset"("bucket" "text", "object_path" "text") RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
    select (bucket = 'menu-media-originals' and exists (select 1 from public.product_media where storage_path = object_path))
        or (bucket = 'restaurant-assets' and exists (select 1 from public.restaurants where logo_path = object_path or cover_path = object_path));
$$;


ALTER FUNCTION "private"."is_registered_asset"("bucket" "text", "object_path" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."is_super_admin"() RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
    select exists (
        select 1 from public.profiles
        where id = (select auth.uid()) and role = 'super_admin'
    );
$$;


ALTER FUNCTION "private"."is_super_admin"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."lock_highlight_changes"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
begin
    perform pg_advisory_xact_lock(hashtextextended(coalesce(new.restaurant_id, old.restaurant_id)::text, 11));
    if tg_op = 'DELETE' then return old; end if;
    return new;
end;
$$;


ALTER FUNCTION "private"."lock_highlight_changes"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."protect_highlight_category"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
    if tg_op = 'DELETE' then
        if old.is_highlight then raise exception 'Destaques é uma categoria obrigatória.' using errcode = '23514'; end if;
        return old;
    end if;
    if tg_op = 'UPDATE' and (old.is_highlight is distinct from new.is_highlight or
        (old.is_highlight and (new.name, new.slug, new.parent_id) is distinct from (old.name, old.slug, old.parent_id))) then
        raise exception 'A categoria Destaques é gerenciada pelo sistema.' using errcode = '23514';
    end if;
    if new.is_highlight and (new.name <> 'Destaques' or new.parent_id is not null) then
        raise exception 'Destaques precisa ser uma categoria de primeiro nível.' using errcode = '23514';
    end if;
    if exists (select 1 from public.menu_categories where id = new.parent_id and is_highlight) then
        raise exception 'Destaques não admite subcategorias.' using errcode = '23514';
    end if;
    return new;
end;
$$;


ALTER FUNCTION "private"."protect_highlight_category"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."protect_media_file_fields"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
begin
    if (new.id, new.restaurant_id, new.product_id, new.media_type, new.storage_path, new.byte_size, new.content_type)
        is distinct from (old.id, old.restaurant_id, old.product_id, old.media_type, old.storage_path, old.byte_size, old.content_type) then
        raise exception 'Os dados do arquivo original são imutáveis.' using errcode = '23514';
    end if;
    return new;
end;
$$;


ALTER FUNCTION "private"."protect_media_file_fields"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."protect_restaurant_fields"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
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


ALTER FUNCTION "private"."protect_restaurant_fields"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."protect_unit_fields"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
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


ALTER FUNCTION "private"."protect_unit_fields"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."public_engagement_product"("target_brand" "uuid", "target_product" "uuid") RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
    select exists (select 1 from public.products p join public.restaurants r on r.id = p.restaurant_id
        join public.menu_products mp on mp.product_id = p.id
        join public.menus m on m.id = mp.menu_id and m.publication_status = 'published'
        join public.unit_menus um on um.menu_id = m.id and um.enabled
        join public.restaurant_units u on u.id = um.unit_id and u.status = 'active'
        where p.id = target_product and p.restaurant_id = target_brand and p.publication_status = 'published' and r.status = 'active'
        and exists (select 1 from public.menu_category_products l where l.menu_id = m.id and l.product_id = p.id));
$$;


ALTER FUNCTION "private"."public_engagement_product"("target_brand" "uuid", "target_product" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."register_catalog_slug"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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


ALTER FUNCTION "private"."register_catalog_slug"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."register_restaurant_slug"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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


ALTER FUNCTION "private"."register_restaurant_slug"() OWNER TO "postgres";


CREATE FUNCTION "private"."remove_uncategorized_menu_product"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
begin
    if tg_op = 'UPDATE' and (new.menu_id, new.product_id) = (old.menu_id, old.product_id) then
        return null;
    end if;
    delete from public.menu_products as membership
    where membership.menu_id = old.menu_id and membership.product_id = old.product_id
      and not exists (
        select 1 from public.menu_category_products as link
        where link.menu_id = membership.menu_id and link.product_id = membership.product_id
      );
    return null;
end;
$$;


ALTER FUNCTION "private"."remove_uncategorized_menu_product"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."require_product_prices_enabled"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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


ALTER FUNCTION "private"."require_product_prices_enabled"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."set_comment_author"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
    select display_name into new.author_name from public.customer_profiles where user_id = new.user_id;
    if new.author_name is null then raise exception 'Defina seu nome público antes de comentar.' using errcode = '23514'; end if;
    return new;
end;
$$;


ALTER FUNCTION "private"."set_comment_author"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."set_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
begin
    new.updated_at = now();
    return new;
end;
$$;


ALTER FUNCTION "private"."set_updated_at"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."storage_brand_id"("object_name" "text") RETURNS "uuid"
    LANGUAGE "sql" IMMUTABLE
    SET "search_path" TO ''
    AS $_$
    select case when split_part(object_name, '/', 1) ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
        then split_part(object_name, '/', 1)::uuid else null end;
$_$;


ALTER FUNCTION "private"."storage_brand_id"("object_name" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."validate_category_tree"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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
            where ancestors.depth <= 2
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
            where subtree.depth <= 2
        )
        select coalesce(max(depth), 1) into subtree_depth from subtree;
    end if;

    if parent_depth + subtree_depth > 2 then
        raise exception 'A árvore de categorias admite até dois níveis.' using errcode = '23514';
    end if;
    return new;
end;
$$;


ALTER FUNCTION "private"."validate_category_tree"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "private"."verify_product_original"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
    if (select auth.uid()) is null then return new; end if;
    if split_part(new.storage_path, '/', 2) <> new.product_id::text or not exists (
        select 1 from storage.objects where bucket_id = 'menu-media-originals' and name = new.storage_path
        and metadata->>'mimetype' = new.content_type and (metadata->>'size')::bigint = new.byte_size
    ) then
        raise exception 'O arquivo original e seus metadados precisam existir no armazenamento deste produto.' using errcode = '23514';
    end if;
    return new;
end;
$$;


ALTER FUNCTION "private"."verify_product_original"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."analytics_report"("start_day" "date", "end_day" "date", "target_restaurant" "uuid" DEFAULT NULL::"uuid") RETURNS TABLE("dimension" "text", "label" "text", "total" bigint)
    LANGUAGE "sql" STABLE
    SET "search_path" TO ''
    AS $$
    with scoped as materialized (select * from public.analytics_daily where day between start_day and end_day
        and (target_restaurant is null or restaurant_id = target_restaurant))
    select 'access'::text, 'Acessos'::text, coalesce(sum(page_access_count), 0)::bigint from scoped
    union all select 'category_view', 'Visualizações de categorias', coalesce(sum(event_count), 0)::bigint from scoped where event_type = 'category_view'
    union all select 'product_view', 'Visualizações de produtos', coalesce(sum(event_count), 0)::bigint from scoped where event_type = 'product_view'
    union all select 'day', day::text, sum(page_access_count)::bigint from scoped group by day
    union all select 'device', device::text, sum(page_access_count)::bigint from scoped group by device
    union all select 'referrer', coalesce(referrer_host, 'Acesso direto'), sum(page_access_count)::bigint from scoped group by referrer_host
    union all select 'unit', brand.name || ' · ' || coalesce(unit.name, 'Página da marca'), sum(source.page_access_count)::bigint
    from scoped source join public.restaurants brand on brand.id = source.restaurant_id left join public.restaurant_units unit on unit.id = source.unit_id
    group by brand.id, brand.name, unit.id, unit.name
    union all select 'category', concat_ws(' · ', case when target_restaurant is null then brand.name end, menu.name, category.name), sum(source.event_count)::bigint
    from scoped source join public.menu_categories category on category.id = source.category_id join public.restaurants brand on brand.id = source.restaurant_id
    join public.menus menu on menu.id = source.menu_id where source.event_type = 'category_view' group by brand.name, menu.name, category.id, category.name
    union all select 'product', concat_ws(' · ', case when target_restaurant is null then brand.name end, product.name), sum(source.event_count)::bigint
    from scoped source join public.products product on product.id = source.product_id join public.restaurants brand on brand.id = source.restaurant_id
    where source.event_type = 'product_view' group by brand.name, product.id, product.name
    union all select 'product_duration', concat_ws(' · ', case when target_restaurant is null then brand.name end, product.name),
        round(sum(source.duration_ms) / nullif(sum(source.measured_count), 0))::bigint
    from scoped source join public.products product on product.id = source.product_id join public.restaurants brand on brand.id = source.restaurant_id
    where source.event_type = 'product_view' group by brand.name, product.id, product.name having sum(source.measured_count) > 0;
$$;


ALTER FUNCTION "public"."analytics_report"("start_day" "date", "end_day" "date", "target_restaurant" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."assign_product_category"("target_product" "uuid", "target_category" "uuid") RETURNS "void"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
declare category public.menu_categories%rowtype;
begin
    select * into strict category from public.menu_categories where id = target_category;
    if not private.can_manage_shared_content(category.restaurant_id) then
        raise exception 'O catálogo compartilhado exige autorização específica.' using errcode = '42501';
    end if;
    perform pg_advisory_xact_lock(hashtextextended(category.restaurant_id::text, 11));
    insert into public.menu_products (restaurant_id, menu_id, product_id)
    values (category.restaurant_id, category.menu_id, target_product)
    on conflict (menu_id, product_id) do nothing;
    insert into public.menu_category_products (restaurant_id, menu_id, category_id, product_id)
    values (category.restaurant_id, category.menu_id, category.id, target_product)
    on conflict (category_id, product_id) do nothing;
end;
$$;


ALTER FUNCTION "public"."assign_product_category"("target_product" "uuid", "target_category" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."assign_restaurant_admin"("target_user" "uuid", "target_restaurant" "uuid", "target_units" "uuid"[], "shared_content" boolean) RETURNS "void"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
declare
    existing_restaurant uuid;
    current_role public.app_role;
begin
    if not private.is_super_admin() then
        raise exception 'Somente o super admin pode atribuir acessos administrativos.' using errcode = '42501';
    end if;

    select role into strict current_role from public.profiles where id = target_user for update;
    if current_role = 'super_admin' then
        raise exception 'Uma conta de super admin não pode ser vinculada como admin de restaurante.' using errcode = '23514';
    end if;

    select restaurant_id into existing_restaurant from public.restaurant_admins where user_id = target_user;
    if existing_restaurant is not null and existing_restaurant <> target_restaurant then
        raise exception 'O administrador já possui vínculo com outra marca.' using errcode = '23514';
    end if;

    if not exists (select 1 from public.restaurants where id = target_restaurant)
        or exists (
            select 1 from unnest(coalesce(target_units, '{}'::uuid[])) as requested(unit_id)
            where not exists (
                select 1 from public.restaurant_units where id = requested.unit_id and restaurant_id = target_restaurant
            )
        ) then
        raise exception 'A marca ou as unidades informadas são inválidas.' using errcode = '23514';
    end if;

    update public.profiles set role = 'admin' where id = target_user;
    insert into public.restaurant_admins (user_id, restaurant_id, manage_shared_content)
    values (target_user, target_restaurant, shared_content)
    on conflict (user_id) do update set manage_shared_content = excluded.manage_shared_content;

    delete from public.restaurant_admin_units where user_id = target_user;
    insert into public.restaurant_admin_units (user_id, restaurant_id, unit_id)
    select distinct target_user, target_restaurant, requested.unit_id
    from unnest(coalesce(target_units, '{}'::uuid[])) as requested(unit_id);
end;
$$;


ALTER FUNCTION "public"."assign_restaurant_admin"("target_user" "uuid", "target_restaurant" "uuid", "target_units" "uuid"[], "shared_content" boolean) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."ensure_customer_profile"() RETURNS "void"
    LANGUAGE "sql"
    SET "search_path" TO ''
    AS $$
    insert into public.customer_profiles (user_id)
    values ((select auth.uid()))
    on conflict (user_id) do nothing;
$$;


ALTER FUNCTION "public"."ensure_customer_profile"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."platform_storage_usage"() RETURNS TABLE("bucket_name" "text", "files" bigint, "bytes" bigint)
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
    select bucket.id, count(object.id), coalesce(sum((object.metadata->>'size')::bigint), 0)::bigint
    from storage.buckets bucket left join storage.objects object on object.bucket_id = bucket.id
    where bucket.id in ('restaurant-assets', 'menu-media-originals') and (select private.is_super_admin())
    group by bucket.id;
$$;


ALTER FUNCTION "public"."platform_storage_usage"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."product_engagement_totals"("target_brand" "uuid", "target_products" "uuid"[]) RETURNS TABLE("product_id" "uuid", "likes" bigint, "comments" bigint)
    LANGUAGE "sql" STABLE
    SET "search_path" TO ''
    AS $$
    select p.id, (select count(*) from public.product_likes l where l.product_id = p.id),
        (select count(*) from public.product_comments c where c.product_id = p.id)
    from public.products p where p.restaurant_id = target_brand and p.id = any(target_products)
    and private.public_engagement_product(target_brand, p.id);
$$;


ALTER FUNCTION "public"."product_engagement_totals"("target_brand" "uuid", "target_products" "uuid"[]) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."record_analytics_page"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text") RETURNS boolean
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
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


ALTER FUNCTION "public"."record_analytics_page"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."record_feed_event"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text", "focus_duration_ms" bigint DEFAULT NULL::bigint) RETURNS boolean
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
begin
    if (target_category is null) = (target_product is null) or target_unit is null or target_menu is null then return false; end if;
    if focus_duration_ms is not null and (target_product is null or focus_duration_ms < 0) then return false; end if;
    if not exists (select 1 from public.unit_menus um join public.menus m on m.id = um.menu_id
        join public.restaurant_units u on u.id = um.unit_id join public.restaurants r on r.id = um.restaurant_id
        where um.restaurant_id = target_restaurant and um.unit_id = target_unit and um.menu_id = target_menu and um.enabled
        and m.publication_status = 'published' and u.status = 'active' and r.status = 'active') then return false; end if;
    if target_category is not null and not exists (select 1 from public.menu_categories where id = target_category and menu_id = target_menu) then return false; end if;
    if target_product is not null and not exists (select 1 from public.menu_category_products l join public.products p on p.id = l.product_id
        where l.menu_id = target_menu and l.product_id = target_product and p.publication_status = 'published'
        and not exists (select 1 from public.unit_menu_product_availability a where a.unit_id = target_unit and a.menu_id = target_menu
            and a.product_id = target_product and a.availability = 'unavailable_hidden')) then return false; end if;
    insert into public.analytics_events (id, restaurant_id, unit_id, menu_id, category_id, product_id, event_type, device, referrer_host, is_page_access, duration_ms)
    values (event_id, target_restaurant, target_unit, target_menu, target_category, target_product,
        case when target_product is not null then 'product_view'::public.analytics_event_type else 'category_view'::public.analytics_event_type end,
        visitor_device, nullif(left(source_host, 253), ''), false, focus_duration_ms)
    on conflict (id) do update set duration_ms = greatest(public.analytics_events.duration_ms, excluded.duration_ms)
        where not public.analytics_events.is_page_access and public.analytics_events.restaurant_id = excluded.restaurant_id
        and public.analytics_events.unit_id = excluded.unit_id and public.analytics_events.menu_id = excluded.menu_id
        and public.analytics_events.category_id is not distinct from excluded.category_id and public.analytics_events.product_id is not distinct from excluded.product_id;
    return true;
end;
$$;


ALTER FUNCTION "public"."record_feed_event"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text", "focus_duration_ms" bigint) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."record_product_page_focus"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text", "focus_duration_ms" bigint DEFAULT NULL::bigint) RETURNS boolean
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
begin
    if target_category is not null or target_product is null or target_unit is null or target_menu is null
        or (focus_duration_ms is not null and focus_duration_ms < 0) then return false; end if;
    if not public.record_analytics_page(event_id, target_restaurant, target_unit, target_menu, null, target_product, visitor_device, source_host) then
        return false;
    end if;
    if focus_duration_ms is not null then
        update public.analytics_events set duration_ms = greatest(duration_ms, focus_duration_ms)
        where id = event_id and is_page_access and event_type = 'product_view'
        and restaurant_id = target_restaurant and unit_id = target_unit and menu_id = target_menu and product_id = target_product;
    end if;
    return true;
end;
$$;


ALTER FUNCTION "public"."record_product_page_focus"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text", "focus_duration_ms" bigint) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."replace_brand_cuisines"("target_restaurant" "uuid", "target_ids" "uuid"[]) RETURNS "void"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
begin
    if not private.can_manage_shared_content(target_restaurant) then
        raise exception 'O perfil compartilhado exige autorização específica.' using errcode = '42501';
    end if;
    if exists (
        select 1 from unnest(coalesce(target_ids, '{}'::uuid[])) as requested(cuisine_id)
        where not exists (select 1 from public.cuisine_types where id = requested.cuisine_id and active)
    ) then raise exception 'Selecione tipos de cozinha ativos.' using errcode = '23514'; end if;
    delete from public.restaurant_cuisines where restaurant_id = target_restaurant;
    insert into public.restaurant_cuisines (restaurant_id, cuisine_type_id)
    select distinct target_restaurant, requested.cuisine_id
    from unnest(coalesce(target_ids, '{}'::uuid[])) as requested(cuisine_id);
end;
$$;


ALTER FUNCTION "public"."replace_brand_cuisines"("target_restaurant" "uuid", "target_ids" "uuid"[]) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."replace_menu_highlights"("target_menu" "uuid", "target_products" "uuid"[]) RETURNS "void"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
declare category public.menu_categories%rowtype;
begin
    select * into strict category from public.menu_categories where menu_id = target_menu and is_highlight;
    if not private.can_manage_shared_content(category.restaurant_id) then raise exception 'O catálogo compartilhado exige autorização específica.' using errcode = '42501'; end if;
    perform pg_advisory_xact_lock(hashtextextended(category.restaurant_id::text, 11));
    if exists (select 1 from unnest(target_products) p(id) where not exists (
        select 1 from public.menu_products where menu_id = target_menu and product_id = p.id
    )) then raise exception 'Selecione apenas produtos deste cardápio.' using errcode = '23514'; end if;
    insert into public.menu_category_products (restaurant_id, menu_id, category_id, product_id, sort_order)
    select category.restaurant_id, target_menu, category.id, id, min(ordinality)::integer - 1
    from unnest(target_products) with ordinality p(id, ordinality) group by id
    on conflict (category_id, product_id) do update set sort_order = excluded.sort_order;
    delete from public.menu_category_products
    where category_id = category.id and not exists (
        select 1 from unnest(target_products) as selected(id) where selected.id = product_id
    );
end;
$$;


ALTER FUNCTION "public"."replace_menu_highlights"("target_menu" "uuid", "target_products" "uuid"[]) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."replace_product_dietary"("target_product" "uuid", "target_ids" "uuid"[]) RETURNS "void"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
declare
    product public.products%rowtype;
begin
    select * into strict product from public.products where id = target_product for update;
    if not private.can_manage_shared_content(product.restaurant_id) then
        raise exception 'O catálogo compartilhado exige autorização específica.' using errcode = '42501';
    end if;
    if exists (
        select 1 from unnest(coalesce(target_ids, '{}'::uuid[])) as requested(tag_id)
        where not exists (select 1 from public.dietary_characteristics where id = requested.tag_id and active)
    ) then raise exception 'Selecione características alimentares ativas.' using errcode = '23514'; end if;
    delete from public.product_dietary_characteristics where product_id = target_product;
    insert into public.product_dietary_characteristics (restaurant_id, product_id, dietary_characteristic_id)
    select distinct product.restaurant_id, product.id, requested.tag_id
    from unnest(coalesce(target_ids, '{}'::uuid[])) as requested(tag_id);
end;
$$;


ALTER FUNCTION "public"."replace_product_dietary"("target_product" "uuid", "target_ids" "uuid"[]) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."save_product_variant"("target_product" "uuid", "target_variant" "uuid", "variant_name" "text", "variant_order" integer, "variant_amount" bigint) RETURNS "uuid"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
declare
    product public.products%rowtype;
    saved_variant uuid;
begin
    select * into strict product from public.products where id = target_product for update;
    if not private.can_manage_shared_content(product.restaurant_id) then
        raise exception 'O catálogo compartilhado exige autorização específica.' using errcode = '42501';
    end if;
    if product.has_prices and (variant_amount is null or variant_amount < 0) then
        raise exception 'Informe o preço da variação.' using errcode = '23514';
    end if;
    if not product.has_prices and variant_amount is not null then
        raise exception 'O produto não possui preços informados pela marca.' using errcode = '23514';
    end if;

    if target_variant is null then
        insert into public.product_variants (restaurant_id, product_id, name, sort_order)
        values (product.restaurant_id, product.id, variant_name, variant_order)
        returning id into saved_variant;
    else
        update public.product_variants set name = variant_name, sort_order = variant_order
        where id = target_variant and product_id = target_product and restaurant_id = product.restaurant_id
        returning id into saved_variant;
        if saved_variant is null then raise exception 'Variação inválida.' using errcode = '23514'; end if;
    end if;

    if product.has_prices then
        insert into public.product_prices (restaurant_id, product_id, variant_id, amount_minor)
        values (product.restaurant_id, product.id, saved_variant, variant_amount)
        on conflict (product_id, variant_id, menu_id, unit_id) do update set amount_minor = excluded.amount_minor;
    end if;
    return saved_variant;
end;
$$;


ALTER FUNCTION "public"."save_product_variant"("target_product" "uuid", "target_variant" "uuid", "variant_name" "text", "variant_order" integer, "variant_amount" bigint) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."set_product_cover"("target_product" "uuid", "target_media" "uuid") RETURNS "void"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
declare product public.products%rowtype;
begin
    select * into strict product from public.products where id = target_product for update;
    if not private.can_manage_shared_content(product.restaurant_id) then
        raise exception 'O catálogo compartilhado exige autorização específica.' using errcode = '42501';
    end if;
    if not exists (select 1 from public.product_media where id = target_media and product_id = target_product) then
        raise exception 'A mídia não pertence ao produto.' using errcode = '23514';
    end if;
    update public.product_media set is_cover = false where product_id = target_product and is_cover;
    update public.product_media set is_cover = true where id = target_media and product_id = target_product;
end;
$$;


ALTER FUNCTION "public"."set_product_cover"("target_product" "uuid", "target_media" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."set_product_pricing"("target_product" "uuid", "provide_prices" boolean, "product_amount" bigint, "variant_amounts" "jsonb") RETURNS "void"
    LANGUAGE "plpgsql"
    SET "search_path" TO ''
    AS $$
declare
    product public.products%rowtype;
begin
    select * into strict product from public.products where id = target_product for update;
    if not private.can_manage_shared_content(product.restaurant_id) then
        raise exception 'O catálogo compartilhado exige autorização específica.' using errcode = '42501';
    end if;

    if not provide_prices then
        update public.products set has_prices = false where id = target_product;
        return;
    end if;

    if product_amount is null or product_amount < 0 or variant_amounts is null or jsonb_typeof(variant_amounts) <> 'object'
        or exists (
            select 1 from public.product_variants as variant
            where variant.product_id = target_product
              and (variant_amounts ->> variant.id::text is null or (variant_amounts ->> variant.id::text)::bigint < 0)
        ) then
        raise exception 'Informe todos os valores do produto e de suas variações.' using errcode = '23514';
    end if;

    update public.products set has_prices = true where id = target_product;
    insert into public.product_prices (restaurant_id, product_id, amount_minor)
    values (product.restaurant_id, product.id, product_amount)
    on conflict (product_id, variant_id, menu_id, unit_id) do update set amount_minor = excluded.amount_minor;

    insert into public.product_prices (restaurant_id, product_id, variant_id, amount_minor)
    select product.restaurant_id, product.id, variant.id, (variant_amounts ->> variant.id::text)::bigint
    from public.product_variants as variant where variant.product_id = target_product
    on conflict (product_id, variant_id, menu_id, unit_id) do update set amount_minor = excluded.amount_minor;
end;
$$;


ALTER FUNCTION "public"."set_product_pricing"("target_product" "uuid", "provide_prices" boolean, "product_amount" bigint, "variant_amounts" "jsonb") OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."analytics_daily" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "day" "date" NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "unit_id" "uuid",
    "menu_id" "uuid",
    "category_id" "uuid",
    "product_id" "uuid",
    "event_type" "public"."analytics_event_type" NOT NULL,
    "device" "public"."analytics_device" NOT NULL,
    "referrer_host" "text",
    "event_count" bigint NOT NULL,
    "page_access_count" bigint DEFAULT 0 NOT NULL,
    "duration_ms" bigint DEFAULT 0 NOT NULL,
    "measured_count" bigint DEFAULT 0 NOT NULL,
    CONSTRAINT "analytics_daily_event_count_check" CHECK (("event_count" >= 0))
);


ALTER TABLE "public"."analytics_daily" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."analytics_events" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "unit_id" "uuid",
    "menu_id" "uuid",
    "category_id" "uuid",
    "product_id" "uuid",
    "event_type" "public"."analytics_event_type" NOT NULL,
    "device" "public"."analytics_device" NOT NULL,
    "referrer_host" "text",
    "session_hash" "text",
    "occurred_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "is_page_access" boolean DEFAULT true NOT NULL,
    "duration_ms" bigint,
    CONSTRAINT "analytics_events_check" CHECK ((("event_type" <> 'category_view'::"public"."analytics_event_type") OR (("unit_id" IS NOT NULL) AND ("menu_id" IS NOT NULL) AND ("category_id" IS NOT NULL)))),
    CONSTRAINT "analytics_events_check1" CHECK ((("event_type" <> 'product_view'::"public"."analytics_event_type") OR (("unit_id" IS NOT NULL) AND ("menu_id" IS NOT NULL) AND ("product_id" IS NOT NULL)))),
    CONSTRAINT "analytics_events_check2" CHECK ((("duration_ms" IS NULL) OR (("duration_ms" >= 0) AND ("event_type" = 'product_view'::"public"."analytics_event_type"))))
);


ALTER TABLE "public"."analytics_events" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."cuisine_types" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "slug" "text" NOT NULL,
    "name" "text" NOT NULL,
    "active" boolean DEFAULT true NOT NULL,
    CONSTRAINT "cuisine_types_name_check" CHECK (("length"("btrim"("name")) > 0)),
    CONSTRAINT "cuisine_types_slug_check" CHECK (("slug" ~ '^[a-z0-9]+(-[a-z0-9]+)*$'::"text"))
);


ALTER TABLE "public"."cuisine_types" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."customer_profiles" (
    "user_id" "uuid" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "display_name" "text",
    CONSTRAINT "customer_profiles_display_name_check" CHECK ((("display_name" IS NULL) OR ("length"("btrim"("display_name")) > 0)))
);


ALTER TABLE "public"."customer_profiles" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."dietary_characteristics" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "slug" "text" NOT NULL,
    "name" "text" NOT NULL,
    "active" boolean DEFAULT true NOT NULL,
    CONSTRAINT "dietary_characteristics_name_check" CHECK (("length"("btrim"("name")) > 0)),
    CONSTRAINT "dietary_characteristics_slug_check" CHECK (("slug" ~ '^[a-z0-9]+(-[a-z0-9]+)*$'::"text"))
);


ALTER TABLE "public"."dietary_characteristics" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."features" (
    "key" "text" NOT NULL,
    "name" "text" NOT NULL,
    "is_paid" boolean NOT NULL,
    CONSTRAINT "features_key_check" CHECK (("key" ~ '^[a-z0-9]+(-[a-z0-9]+)*$'::"text")),
    CONSTRAINT "features_name_check" CHECK (("length"("btrim"("name")) > 0))
);


ALTER TABLE "public"."features" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."menu_categories" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "menu_id" "uuid" NOT NULL,
    "parent_id" "uuid",
    "slug" "text" NOT NULL,
    "name" "text" NOT NULL,
    "sort_order" integer DEFAULT 0 NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "is_highlight" boolean DEFAULT false NOT NULL,
    CONSTRAINT "menu_categories_check" CHECK (("parent_id" IS DISTINCT FROM "id")),
    CONSTRAINT "menu_categories_name_check" CHECK (("length"("btrim"("name")) > 0)),
    CONSTRAINT "menu_categories_slug_check" CHECK (("slug" ~ '^[a-z0-9]+(-[a-z0-9]+)*$'::"text"))
);


ALTER TABLE "public"."menu_categories" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."menu_category_products" (
    "restaurant_id" "uuid" NOT NULL,
    "menu_id" "uuid" NOT NULL,
    "category_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "sort_order" integer DEFAULT 0 NOT NULL
);


ALTER TABLE "public"."menu_category_products" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."menu_category_slug_history" (
    "restaurant_id" "uuid" NOT NULL,
    "menu_id" "uuid" NOT NULL,
    "category_id" "uuid" NOT NULL,
    "slug" "text" NOT NULL
);


ALTER TABLE "public"."menu_category_slug_history" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."menu_hours" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "menu_id" "uuid" NOT NULL,
    "day_of_week" smallint NOT NULL,
    "opens_at" time without time zone NOT NULL,
    "closes_at" time without time zone NOT NULL,
    CONSTRAINT "menu_hours_day_of_week_check" CHECK ((("day_of_week" >= 0) AND ("day_of_week" <= 6)))
);


ALTER TABLE "public"."menu_hours" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."menu_products" (
    "restaurant_id" "uuid" NOT NULL,
    "menu_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "sort_order" integer DEFAULT 0 NOT NULL
);


ALTER TABLE "public"."menu_products" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."menu_slug_history" (
    "restaurant_id" "uuid" NOT NULL,
    "menu_id" "uuid" NOT NULL,
    "slug" "text" NOT NULL
);


ALTER TABLE "public"."menu_slug_history" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."menus" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "slug" "text" NOT NULL,
    "name" "text" NOT NULL,
    "description" "text",
    "publication_status" "public"."publication_status" DEFAULT 'draft'::"public"."publication_status" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "menus_name_check" CHECK (("length"("btrim"("name")) > 0)),
    CONSTRAINT "menus_slug_check" CHECK (("slug" ~ '^[a-z0-9]+(-[a-z0-9]+)*$'::"text"))
);


ALTER TABLE "public"."menus" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."platform_media_limits" (
    "singleton" boolean DEFAULT true NOT NULL,
    "max_photos_per_product" integer NOT NULL,
    "max_photo_bytes" bigint NOT NULL,
    "max_videos_per_product" integer NOT NULL,
    "max_video_bytes" bigint NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "platform_media_limits_max_photo_bytes_check" CHECK (("max_photo_bytes" > 0)),
    CONSTRAINT "platform_media_limits_max_photos_per_product_check" CHECK (("max_photos_per_product" >= 0)),
    CONSTRAINT "platform_media_limits_max_video_bytes_check" CHECK (("max_video_bytes" > 0)),
    CONSTRAINT "platform_media_limits_max_videos_per_product_check" CHECK ((("max_videos_per_product" >= 0) AND ("max_videos_per_product" <= 3))),
    CONSTRAINT "platform_media_limits_singleton_check" CHECK ("singleton")
);


ALTER TABLE "public"."platform_media_limits" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."product_comments" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "user_id" "uuid" DEFAULT "auth"."uid"() NOT NULL,
    "author_name" "text" NOT NULL,
    "body" "text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "product_comments_body_check" CHECK (("length"("btrim"("body")) > 0))
);


ALTER TABLE "public"."product_comments" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."product_dietary_characteristics" (
    "restaurant_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "dietary_characteristic_id" "uuid" NOT NULL
);


ALTER TABLE "public"."product_dietary_characteristics" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."product_likes" (
    "restaurant_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "user_id" "uuid" DEFAULT "auth"."uid"() NOT NULL
);


ALTER TABLE "public"."product_likes" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."product_media" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "media_type" "public"."media_type" NOT NULL,
    "storage_path" "text" NOT NULL,
    "byte_size" bigint NOT NULL,
    "alt_text" "text",
    "sort_order" integer DEFAULT 0 NOT NULL,
    "is_cover" boolean DEFAULT false NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "content_type" "text" NOT NULL,
    CONSTRAINT "product_media_allowed_format" CHECK (((("media_type" = 'photo'::"public"."media_type") AND ("content_type" = ANY (ARRAY['image/jpeg'::"text", 'image/png'::"text", 'image/webp'::"text"]))) OR (("media_type" = 'video'::"public"."media_type") AND ("content_type" = ANY (ARRAY['video/mp4'::"text", 'video/webm'::"text"]))))),
    CONSTRAINT "product_media_byte_size_check" CHECK (("byte_size" > 0)),
    CONSTRAINT "product_media_original_path_brand" CHECK (("split_part"("storage_path", '/'::"text", 1) = ("restaurant_id")::"text"))
);


ALTER TABLE "public"."product_media" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."product_prices" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "variant_id" "uuid",
    "menu_id" "uuid",
    "unit_id" "uuid",
    "amount_minor" bigint NOT NULL,
    "currency" "text" DEFAULT 'BRL'::"text" NOT NULL,
    "currency_code" "text" DEFAULT 'BRL'::"text" NOT NULL,
    CONSTRAINT "product_prices_amount_minor_check" CHECK (("amount_minor" >= 0)),
    CONSTRAINT "product_prices_check" CHECK ((("unit_id" IS NULL) OR ("menu_id" IS NOT NULL))),
    CONSTRAINT "product_prices_currency_check" CHECK (("currency" = 'BRL'::"text")),
    CONSTRAINT "product_prices_currency_code_check" CHECK (("currency_code" = 'BRL'::"text"))
);


ALTER TABLE "public"."product_prices" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."product_slug_history" (
    "restaurant_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "slug" "text" NOT NULL
);


ALTER TABLE "public"."product_slug_history" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."product_variants" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "name" "text" NOT NULL,
    "sort_order" integer DEFAULT 0 NOT NULL,
    CONSTRAINT "product_variants_name_check" CHECK (("length"("btrim"("name")) > 0))
);


ALTER TABLE "public"."product_variants" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."products" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "slug" "text" NOT NULL,
    "name" "text" DEFAULT ''::"text" NOT NULL,
    "description" "text" DEFAULT ''::"text" NOT NULL,
    "has_prices" boolean DEFAULT false NOT NULL,
    "publication_status" "public"."publication_status" DEFAULT 'draft'::"public"."publication_status" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "products_slug_check" CHECK (("slug" ~ '^[a-z0-9]+(-[a-z0-9]+)*$'::"text"))
);


ALTER TABLE "public"."products" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."profiles" (
    "id" "uuid" NOT NULL,
    "role" "public"."app_role" DEFAULT 'customer'::"public"."app_role" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."profiles" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."restaurant_admin_units" (
    "user_id" "uuid" NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "unit_id" "uuid" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."restaurant_admin_units" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."restaurant_admins" (
    "user_id" "uuid" NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "manage_shared_content" boolean DEFAULT false NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."restaurant_admins" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."restaurant_cuisines" (
    "restaurant_id" "uuid" NOT NULL,
    "cuisine_type_id" "uuid" NOT NULL
);


ALTER TABLE "public"."restaurant_cuisines" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."restaurant_features" (
    "restaurant_id" "uuid" NOT NULL,
    "feature_key" "text" NOT NULL,
    "enabled" boolean NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "restaurant_features_check" CHECK ((("feature_key" <> 'menu'::"text") OR "enabled"))
);


ALTER TABLE "public"."restaurant_features" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."restaurant_slug_history" (
    "slug" "text" NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."restaurant_slug_history" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."restaurant_unit_hours" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "unit_id" "uuid" NOT NULL,
    "day_of_week" smallint NOT NULL,
    "opens_at" time without time zone NOT NULL,
    "closes_at" time without time zone NOT NULL,
    CONSTRAINT "restaurant_unit_hours_day_of_week_check" CHECK ((("day_of_week" >= 0) AND ("day_of_week" <= 6)))
);


ALTER TABLE "public"."restaurant_unit_hours" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."restaurant_unit_slug_history" (
    "restaurant_id" "uuid" NOT NULL,
    "unit_id" "uuid" NOT NULL,
    "slug" "text" NOT NULL
);


ALTER TABLE "public"."restaurant_unit_slug_history" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."restaurant_units" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "restaurant_id" "uuid" NOT NULL,
    "slug" "text" NOT NULL,
    "name" "text" NOT NULL,
    "address_line" "text",
    "address_complement" "text",
    "district" "text",
    "city" "text",
    "state" "text",
    "postal_code" "text",
    "latitude" numeric(9,6),
    "longitude" numeric(9,6),
    "time_zone" "text",
    "contacts" "jsonb" DEFAULT '{}'::"jsonb" NOT NULL,
    "status" "public"."restaurant_status" DEFAULT 'inactive'::"public"."restaurant_status" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "restaurant_units_check" CHECK ((("latitude" IS NULL) = ("longitude" IS NULL))),
    CONSTRAINT "restaurant_units_contacts_check" CHECK (("jsonb_typeof"("contacts") = 'object'::"text")),
    CONSTRAINT "restaurant_units_latitude_check" CHECK ((("latitude" >= ('-90'::integer)::numeric) AND ("latitude" <= (90)::numeric))),
    CONSTRAINT "restaurant_units_longitude_check" CHECK ((("longitude" >= ('-180'::integer)::numeric) AND ("longitude" <= (180)::numeric))),
    CONSTRAINT "restaurant_units_name_check" CHECK (("length"("btrim"("name")) > 0)),
    CONSTRAINT "restaurant_units_slug_check" CHECK (("slug" ~ '^[a-z0-9]+(-[a-z0-9]+)*$'::"text"))
);


ALTER TABLE "public"."restaurant_units" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."restaurants" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "slug" "text" NOT NULL,
    "name" "text" NOT NULL,
    "description" "text",
    "logo_path" "text",
    "cover_path" "text",
    "contacts" "jsonb" DEFAULT '{}'::"jsonb" NOT NULL,
    "social_links" "jsonb" DEFAULT '{}'::"jsonb" NOT NULL,
    "theme" "jsonb" DEFAULT '{}'::"jsonb" NOT NULL,
    "status" "public"."restaurant_status" DEFAULT 'inactive'::"public"."restaurant_status" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "restaurant_asset_paths_own_brand" CHECK (((("logo_path" IS NULL) OR ("split_part"("logo_path", '/'::"text", 1) = ("id")::"text")) AND (("cover_path" IS NULL) OR ("split_part"("cover_path", '/'::"text", 1) = ("id")::"text")))),
    CONSTRAINT "restaurants_contacts_check" CHECK (("jsonb_typeof"("contacts") = 'object'::"text")),
    CONSTRAINT "restaurants_name_check" CHECK (("length"("btrim"("name")) > 0)),
    CONSTRAINT "restaurants_slug_check" CHECK ((("slug" ~ '^[a-z0-9]+(-[a-z0-9]+)*$'::"text") AND ("slug" <> ALL (ARRAY['admin'::"text", 'super-admin'::"text", 'api'::"text", 'auth'::"text", 'login'::"text", 'conta'::"text", 'media'::"text"])))),
    CONSTRAINT "restaurants_social_links_check" CHECK (("jsonb_typeof"("social_links") = 'object'::"text")),
    CONSTRAINT "restaurants_theme_check" CHECK (("jsonb_typeof"("theme") = 'object'::"text"))
);


ALTER TABLE "public"."restaurants" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."unit_menu_product_availability" (
    "restaurant_id" "uuid" NOT NULL,
    "unit_id" "uuid" NOT NULL,
    "menu_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "availability" "public"."product_availability" NOT NULL
);


ALTER TABLE "public"."unit_menu_product_availability" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."unit_menus" (
    "restaurant_id" "uuid" NOT NULL,
    "unit_id" "uuid" NOT NULL,
    "menu_id" "uuid" NOT NULL,
    "sort_order" integer DEFAULT 0 NOT NULL,
    "enabled" boolean DEFAULT true NOT NULL
);


ALTER TABLE "public"."unit_menus" OWNER TO "postgres";


ALTER TABLE ONLY "public"."analytics_daily"
    ADD CONSTRAINT "analytics_daily_day_restaurant_id_unit_id_menu_id_category__key" UNIQUE NULLS NOT DISTINCT ("day", "restaurant_id", "unit_id", "menu_id", "category_id", "product_id", "event_type", "device", "referrer_host");



ALTER TABLE ONLY "public"."analytics_daily"
    ADD CONSTRAINT "analytics_daily_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."analytics_events"
    ADD CONSTRAINT "analytics_events_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."cuisine_types"
    ADD CONSTRAINT "cuisine_types_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."cuisine_types"
    ADD CONSTRAINT "cuisine_types_slug_key" UNIQUE ("slug");



ALTER TABLE ONLY "public"."customer_profiles"
    ADD CONSTRAINT "customer_profiles_pkey" PRIMARY KEY ("user_id");



ALTER TABLE ONLY "public"."dietary_characteristics"
    ADD CONSTRAINT "dietary_characteristics_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."dietary_characteristics"
    ADD CONSTRAINT "dietary_characteristics_slug_key" UNIQUE ("slug");



ALTER TABLE ONLY "public"."features"
    ADD CONSTRAINT "features_pkey" PRIMARY KEY ("key");



ALTER TABLE ONLY "public"."menu_categories"
    ADD CONSTRAINT "menu_categories_id_menu_id_restaurant_id_key" UNIQUE ("id", "menu_id", "restaurant_id");



ALTER TABLE ONLY "public"."menu_categories"
    ADD CONSTRAINT "menu_categories_menu_id_slug_key" UNIQUE ("menu_id", "slug");



ALTER TABLE ONLY "public"."menu_categories"
    ADD CONSTRAINT "menu_categories_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."menu_category_products"
    ADD CONSTRAINT "menu_category_products_pkey" PRIMARY KEY ("category_id", "product_id");



ALTER TABLE ONLY "public"."menu_category_slug_history"
    ADD CONSTRAINT "menu_category_slug_history_pkey" PRIMARY KEY ("menu_id", "slug");



ALTER TABLE ONLY "public"."menu_hours"
    ADD CONSTRAINT "menu_hours_menu_id_day_of_week_opens_at_closes_at_key" UNIQUE ("menu_id", "day_of_week", "opens_at", "closes_at");



ALTER TABLE ONLY "public"."menu_hours"
    ADD CONSTRAINT "menu_hours_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."menu_products"
    ADD CONSTRAINT "menu_products_menu_id_product_id_restaurant_id_key" UNIQUE ("menu_id", "product_id", "restaurant_id");



ALTER TABLE ONLY "public"."menu_products"
    ADD CONSTRAINT "menu_products_pkey" PRIMARY KEY ("menu_id", "product_id");



ALTER TABLE ONLY "public"."menu_slug_history"
    ADD CONSTRAINT "menu_slug_history_pkey" PRIMARY KEY ("restaurant_id", "slug");



ALTER TABLE ONLY "public"."menus"
    ADD CONSTRAINT "menus_id_restaurant_id_key" UNIQUE ("id", "restaurant_id");



ALTER TABLE ONLY "public"."menus"
    ADD CONSTRAINT "menus_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."menus"
    ADD CONSTRAINT "menus_restaurant_id_slug_key" UNIQUE ("restaurant_id", "slug");



ALTER TABLE ONLY "public"."platform_media_limits"
    ADD CONSTRAINT "platform_media_limits_pkey" PRIMARY KEY ("singleton");



ALTER TABLE ONLY "public"."product_comments"
    ADD CONSTRAINT "product_comments_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."product_dietary_characteristics"
    ADD CONSTRAINT "product_dietary_characteristics_pkey" PRIMARY KEY ("product_id", "dietary_characteristic_id");



ALTER TABLE ONLY "public"."product_likes"
    ADD CONSTRAINT "product_likes_pkey" PRIMARY KEY ("product_id", "user_id");



ALTER TABLE ONLY "public"."product_media"
    ADD CONSTRAINT "product_media_original_path_key" UNIQUE ("storage_path");



ALTER TABLE ONLY "public"."product_media"
    ADD CONSTRAINT "product_media_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."product_prices"
    ADD CONSTRAINT "product_prices_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."product_prices"
    ADD CONSTRAINT "product_prices_product_id_variant_id_menu_id_unit_id_key" UNIQUE NULLS NOT DISTINCT ("product_id", "variant_id", "menu_id", "unit_id");



ALTER TABLE ONLY "public"."product_slug_history"
    ADD CONSTRAINT "product_slug_history_pkey" PRIMARY KEY ("restaurant_id", "slug");



ALTER TABLE ONLY "public"."product_variants"
    ADD CONSTRAINT "product_variants_id_product_id_restaurant_id_key" UNIQUE ("id", "product_id", "restaurant_id");



ALTER TABLE ONLY "public"."product_variants"
    ADD CONSTRAINT "product_variants_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_id_restaurant_id_key" UNIQUE ("id", "restaurant_id");



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_restaurant_id_slug_key" UNIQUE ("restaurant_id", "slug");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."restaurant_admin_units"
    ADD CONSTRAINT "restaurant_admin_units_pkey" PRIMARY KEY ("user_id", "unit_id");



ALTER TABLE ONLY "public"."restaurant_admins"
    ADD CONSTRAINT "restaurant_admins_pkey" PRIMARY KEY ("user_id");



ALTER TABLE ONLY "public"."restaurant_admins"
    ADD CONSTRAINT "restaurant_admins_user_id_restaurant_id_key" UNIQUE ("user_id", "restaurant_id");



ALTER TABLE ONLY "public"."restaurant_cuisines"
    ADD CONSTRAINT "restaurant_cuisines_pkey" PRIMARY KEY ("restaurant_id", "cuisine_type_id");



ALTER TABLE ONLY "public"."restaurant_features"
    ADD CONSTRAINT "restaurant_features_pkey" PRIMARY KEY ("restaurant_id", "feature_key");



ALTER TABLE ONLY "public"."restaurant_slug_history"
    ADD CONSTRAINT "restaurant_slug_history_pkey" PRIMARY KEY ("slug");



ALTER TABLE ONLY "public"."restaurant_unit_hours"
    ADD CONSTRAINT "restaurant_unit_hours_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."restaurant_unit_hours"
    ADD CONSTRAINT "restaurant_unit_hours_unit_id_day_of_week_opens_at_closes_a_key" UNIQUE ("unit_id", "day_of_week", "opens_at", "closes_at");



ALTER TABLE ONLY "public"."restaurant_unit_slug_history"
    ADD CONSTRAINT "restaurant_unit_slug_history_pkey" PRIMARY KEY ("restaurant_id", "slug");



ALTER TABLE ONLY "public"."restaurant_units"
    ADD CONSTRAINT "restaurant_units_id_restaurant_id_key" UNIQUE ("id", "restaurant_id");



ALTER TABLE ONLY "public"."restaurant_units"
    ADD CONSTRAINT "restaurant_units_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."restaurant_units"
    ADD CONSTRAINT "restaurant_units_restaurant_id_slug_key" UNIQUE ("restaurant_id", "slug");



ALTER TABLE ONLY "public"."restaurants"
    ADD CONSTRAINT "restaurants_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."restaurants"
    ADD CONSTRAINT "restaurants_slug_key" UNIQUE ("slug");



ALTER TABLE ONLY "public"."unit_menu_product_availability"
    ADD CONSTRAINT "unit_menu_product_availability_pkey" PRIMARY KEY ("unit_id", "menu_id", "product_id");



ALTER TABLE ONLY "public"."unit_menus"
    ADD CONSTRAINT "unit_menus_pkey" PRIMARY KEY ("unit_id", "menu_id");



ALTER TABLE ONLY "public"."unit_menus"
    ADD CONSTRAINT "unit_menus_unit_id_menu_id_restaurant_id_key" UNIQUE ("unit_id", "menu_id", "restaurant_id");



CREATE INDEX "analytics_daily_brand_day_idx" ON "public"."analytics_daily" USING "btree" ("restaurant_id", "day");



CREATE INDEX "analytics_daily_unit_day_idx" ON "public"."analytics_daily" USING "btree" ("unit_id", "day");



CREATE INDEX "analytics_events_brand_time_idx" ON "public"."analytics_events" USING "btree" ("restaurant_id", "occurred_at");



CREATE INDEX "analytics_events_retention_idx" ON "public"."analytics_events" USING "btree" ("occurred_at");



CREATE INDEX "analytics_events_unit_time_idx" ON "public"."analytics_events" USING "btree" ("unit_id", "occurred_at");



CREATE INDEX "menu_categories_parent_idx" ON "public"."menu_categories" USING "btree" ("parent_id", "menu_id");



CREATE INDEX "menu_category_products_product_id_idx" ON "public"."menu_category_products" USING "btree" ("product_id");



CREATE INDEX "menu_category_slug_history_category_id_idx" ON "public"."menu_category_slug_history" USING "btree" ("category_id");



CREATE UNIQUE INDEX "menu_one_highlight_category" ON "public"."menu_categories" USING "btree" ("menu_id") WHERE "is_highlight";



CREATE INDEX "menu_products_product_id_idx" ON "public"."menu_products" USING "btree" ("product_id");



CREATE INDEX "menu_slug_history_menu_id_idx" ON "public"."menu_slug_history" USING "btree" ("menu_id");



CREATE INDEX "product_comments_product_date_idx" ON "public"."product_comments" USING "btree" ("product_id", "created_at" DESC, "id");



CREATE INDEX "product_comments_user_idx" ON "public"."product_comments" USING "btree" ("user_id");



CREATE INDEX "product_dietary_characteristics_type_idx" ON "public"."product_dietary_characteristics" USING "btree" ("dietary_characteristic_id");



CREATE INDEX "product_likes_user_idx" ON "public"."product_likes" USING "btree" ("user_id");



CREATE UNIQUE INDEX "product_media_one_cover_idx" ON "public"."product_media" USING "btree" ("product_id") WHERE "is_cover";



CREATE INDEX "product_media_product_id_idx" ON "public"."product_media" USING "btree" ("product_id");



CREATE INDEX "product_prices_context_idx" ON "public"."product_prices" USING "btree" ("unit_id", "menu_id", "product_id");



CREATE INDEX "product_prices_variant_idx" ON "public"."product_prices" USING "btree" ("variant_id");



CREATE INDEX "product_slug_history_product_id_idx" ON "public"."product_slug_history" USING "btree" ("product_id");



CREATE INDEX "product_variants_product_id_idx" ON "public"."product_variants" USING "btree" ("product_id");



CREATE INDEX "products_publication_restaurant_idx" ON "public"."products" USING "btree" ("restaurant_id", "publication_status");



CREATE INDEX "restaurant_admin_units_unit_id_idx" ON "public"."restaurant_admin_units" USING "btree" ("unit_id");



CREATE INDEX "restaurant_admins_restaurant_id_idx" ON "public"."restaurant_admins" USING "btree" ("restaurant_id");



CREATE INDEX "restaurant_cuisines_type_id_idx" ON "public"."restaurant_cuisines" USING "btree" ("cuisine_type_id");



CREATE INDEX "restaurant_features_feature_key_idx" ON "public"."restaurant_features" USING "btree" ("feature_key");



CREATE INDEX "restaurant_slug_history_restaurant_id_idx" ON "public"."restaurant_slug_history" USING "btree" ("restaurant_id");



CREATE INDEX "restaurant_unit_slug_history_unit_id_idx" ON "public"."restaurant_unit_slug_history" USING "btree" ("unit_id");



CREATE INDEX "restaurant_units_restaurant_id_idx" ON "public"."restaurant_units" USING "btree" ("restaurant_id");



CREATE INDEX "restaurant_units_status_city_idx" ON "public"."restaurant_units" USING "btree" ("status", "city");



CREATE INDEX "restaurants_status_name_idx" ON "public"."restaurants" USING "btree" ("status", "name");



CREATE INDEX "unit_menu_product_availability_product_idx" ON "public"."unit_menu_product_availability" USING "btree" ("product_id");



CREATE INDEX "unit_menus_menu_id_idx" ON "public"."unit_menus" USING "btree" ("menu_id");



CREATE OR REPLACE TRIGGER "aggregate_analytics_duration" AFTER UPDATE OF "duration_ms" ON "public"."analytics_events" FOR EACH ROW WHEN (("old"."duration_ms" IS DISTINCT FROM "new"."duration_ms")) EXECUTE FUNCTION "private"."aggregate_analytics_duration"();



CREATE OR REPLACE TRIGGER "aggregate_analytics_event" AFTER INSERT ON "public"."analytics_events" FOR EACH ROW EXECUTE FUNCTION "private"."aggregate_analytics_event"();



CREATE OR REPLACE TRIGGER "categories_updated_at" BEFORE UPDATE ON "public"."menu_categories" FOR EACH ROW EXECUTE FUNCTION "private"."set_updated_at"();



CREATE OR REPLACE TRIGGER "clear_product_prices_after_omission" AFTER UPDATE OF "has_prices" ON "public"."products" FOR EACH ROW WHEN (("old"."has_prices" AND (NOT "new"."has_prices"))) EXECUTE FUNCTION "private"."clear_product_prices"();



CREATE OR REPLACE TRIGGER "create_menu_highlights" AFTER INSERT ON "public"."menus" FOR EACH ROW EXECUTE FUNCTION "private"."create_menu_highlights"();



CREATE OR REPLACE TRIGGER "enforce_product_media_limits" BEFORE INSERT ON "public"."product_media" FOR EACH ROW EXECUTE FUNCTION "private"."check_media_limits"();



CREATE OR REPLACE TRIGGER "lock_highlight_links" BEFORE INSERT OR DELETE OR UPDATE ON "public"."menu_category_products" FOR EACH ROW EXECUTE FUNCTION "private"."lock_highlight_changes"();



CREATE OR REPLACE TRIGGER "lock_highlight_menu" BEFORE UPDATE ON "public"."menus" FOR EACH ROW EXECUTE FUNCTION "private"."lock_highlight_changes"();



CREATE OR REPLACE TRIGGER "lock_highlight_products" BEFORE UPDATE OF "publication_status" ON "public"."products" FOR EACH ROW EXECUTE FUNCTION "private"."lock_highlight_changes"();



CREATE OR REPLACE TRIGGER "menus_updated_at" BEFORE UPDATE ON "public"."menus" FOR EACH ROW EXECUTE FUNCTION "private"."set_updated_at"();



CREATE OR REPLACE TRIGGER "platform_media_limits_updated_at" BEFORE UPDATE ON "public"."platform_media_limits" FOR EACH ROW EXECUTE FUNCTION "private"."set_updated_at"();



CREATE OR REPLACE TRIGGER "products_updated_at" BEFORE UPDATE ON "public"."products" FOR EACH ROW EXECUTE FUNCTION "private"."set_updated_at"();



CREATE OR REPLACE TRIGGER "profiles_updated_at" BEFORE UPDATE ON "public"."profiles" FOR EACH ROW EXECUTE FUNCTION "private"."set_updated_at"();



CREATE OR REPLACE TRIGGER "protect_highlight_category" BEFORE INSERT OR DELETE OR UPDATE ON "public"."menu_categories" FOR EACH ROW EXECUTE FUNCTION "private"."protect_highlight_category"();



CREATE OR REPLACE TRIGGER "protect_media_file_fields" BEFORE UPDATE ON "public"."product_media" FOR EACH ROW EXECUTE FUNCTION "private"."protect_media_file_fields"();



CREATE OR REPLACE TRIGGER "protect_restaurant" BEFORE UPDATE ON "public"."restaurants" FOR EACH ROW EXECUTE FUNCTION "private"."protect_restaurant_fields"();



CREATE OR REPLACE TRIGGER "protect_unit" BEFORE UPDATE ON "public"."restaurant_units" FOR EACH ROW EXECUTE FUNCTION "private"."protect_unit_fields"();



CREATE CONSTRAINT TRIGGER "published_menu_highlight_links" AFTER INSERT OR DELETE OR UPDATE ON "public"."menu_category_products" DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION "private"."enforce_published_menu"();



CREATE CONSTRAINT TRIGGER "published_menu_highlight_product" AFTER UPDATE OF "publication_status" ON "public"."products" DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION "private"."enforce_published_menu"();



CREATE CONSTRAINT TRIGGER "published_menu_highlights" AFTER INSERT OR UPDATE ON "public"."menus" DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION "private"."enforce_published_menu"();



CREATE CONSTRAINT TRIGGER "remove_uncategorized_menu_product" AFTER DELETE OR UPDATE ON "public"."menu_category_products" DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION "private"."remove_uncategorized_menu_product"();



CREATE CONSTRAINT TRIGGER "published_product_media_data" AFTER INSERT OR DELETE OR UPDATE ON "public"."product_media" DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION "private"."enforce_published_product"();



CREATE CONSTRAINT TRIGGER "published_product_price_data" AFTER INSERT OR DELETE OR UPDATE ON "public"."product_prices" DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION "private"."enforce_published_product"();



CREATE CONSTRAINT TRIGGER "published_product_required_data" AFTER INSERT OR UPDATE ON "public"."products" DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION "private"."enforce_published_product"();



CREATE CONSTRAINT TRIGGER "published_product_variant_data" AFTER INSERT OR DELETE OR UPDATE ON "public"."product_variants" DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION "private"."enforce_published_product"();



CREATE OR REPLACE TRIGGER "register_category_slug" AFTER INSERT OR UPDATE OF "slug" ON "public"."menu_categories" FOR EACH ROW EXECUTE FUNCTION "private"."register_catalog_slug"();



CREATE OR REPLACE TRIGGER "register_menu_slug" AFTER INSERT OR UPDATE OF "slug" ON "public"."menus" FOR EACH ROW EXECUTE FUNCTION "private"."register_catalog_slug"();



CREATE OR REPLACE TRIGGER "register_product_slug" AFTER INSERT OR UPDATE OF "slug" ON "public"."products" FOR EACH ROW EXECUTE FUNCTION "private"."register_catalog_slug"();



CREATE OR REPLACE TRIGGER "register_unit_slug" AFTER INSERT OR UPDATE OF "slug" ON "public"."restaurant_units" FOR EACH ROW EXECUTE FUNCTION "private"."register_catalog_slug"();



CREATE OR REPLACE TRIGGER "require_product_prices_enabled" BEFORE INSERT OR UPDATE ON "public"."product_prices" FOR EACH ROW EXECUTE FUNCTION "private"."require_product_prices_enabled"();



CREATE OR REPLACE TRIGGER "restaurant_features_updated_at" BEFORE UPDATE ON "public"."restaurant_features" FOR EACH ROW EXECUTE FUNCTION "private"."set_updated_at"();



CREATE OR REPLACE TRIGGER "restaurant_slug_and_feature" AFTER INSERT OR UPDATE OF "slug" ON "public"."restaurants" FOR EACH ROW EXECUTE FUNCTION "private"."register_restaurant_slug"();



CREATE OR REPLACE TRIGGER "restaurant_units_updated_at" BEFORE UPDATE ON "public"."restaurant_units" FOR EACH ROW EXECUTE FUNCTION "private"."set_updated_at"();



CREATE OR REPLACE TRIGGER "restaurants_updated_at" BEFORE UPDATE ON "public"."restaurants" FOR EACH ROW EXECUTE FUNCTION "private"."set_updated_at"();



CREATE OR REPLACE TRIGGER "set_comment_author" BEFORE INSERT ON "public"."product_comments" FOR EACH ROW EXECUTE FUNCTION "private"."set_comment_author"();



CREATE OR REPLACE TRIGGER "validate_category_tree" BEFORE INSERT OR UPDATE ON "public"."menu_categories" FOR EACH ROW EXECUTE FUNCTION "private"."validate_category_tree"();



CREATE OR REPLACE TRIGGER "verify_product_original" BEFORE INSERT ON "public"."product_media" FOR EACH ROW EXECUTE FUNCTION "private"."verify_product_original"();



ALTER TABLE ONLY "public"."analytics_daily"
    ADD CONSTRAINT "analytics_daily_restaurant_id_fkey" FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."analytics_daily"
    ADD CONSTRAINT "analytics_daily_unit_id_restaurant_id_fkey" FOREIGN KEY ("unit_id", "restaurant_id") REFERENCES "public"."restaurant_units"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."analytics_events"
    ADD CONSTRAINT "analytics_events_category_id_menu_id_restaurant_id_fkey" FOREIGN KEY ("category_id", "menu_id", "restaurant_id") REFERENCES "public"."menu_categories"("id", "menu_id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."analytics_events"
    ADD CONSTRAINT "analytics_events_menu_id_restaurant_id_fkey" FOREIGN KEY ("menu_id", "restaurant_id") REFERENCES "public"."menus"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."analytics_events"
    ADD CONSTRAINT "analytics_events_product_id_restaurant_id_fkey" FOREIGN KEY ("product_id", "restaurant_id") REFERENCES "public"."products"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."analytics_events"
    ADD CONSTRAINT "analytics_events_restaurant_id_fkey" FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."analytics_events"
    ADD CONSTRAINT "analytics_events_unit_id_restaurant_id_fkey" FOREIGN KEY ("unit_id", "restaurant_id") REFERENCES "public"."restaurant_units"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."customer_profiles"
    ADD CONSTRAINT "customer_profiles_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."menu_categories"
    ADD CONSTRAINT "menu_categories_menu_id_restaurant_id_fkey" FOREIGN KEY ("menu_id", "restaurant_id") REFERENCES "public"."menus"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."menu_categories"
    ADD CONSTRAINT "menu_categories_parent_id_menu_id_restaurant_id_fkey" FOREIGN KEY ("parent_id", "menu_id", "restaurant_id") REFERENCES "public"."menu_categories"("id", "menu_id", "restaurant_id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."menu_category_products"
    ADD CONSTRAINT "menu_category_products_category_id_menu_id_restaurant_id_fkey" FOREIGN KEY ("category_id", "menu_id", "restaurant_id") REFERENCES "public"."menu_categories"("id", "menu_id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."menu_category_products"
    ADD CONSTRAINT "menu_category_products_menu_id_product_id_restaurant_id_fkey" FOREIGN KEY ("menu_id", "product_id", "restaurant_id") REFERENCES "public"."menu_products"("menu_id", "product_id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."menu_category_slug_history"
    ADD CONSTRAINT "menu_category_slug_history_category_id_menu_id_restaurant__fkey" FOREIGN KEY ("category_id", "menu_id", "restaurant_id") REFERENCES "public"."menu_categories"("id", "menu_id", "restaurant_id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."menu_hours"
    ADD CONSTRAINT "menu_hours_menu_id_restaurant_id_fkey" FOREIGN KEY ("menu_id", "restaurant_id") REFERENCES "public"."menus"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."menu_products"
    ADD CONSTRAINT "menu_products_menu_id_restaurant_id_fkey" FOREIGN KEY ("menu_id", "restaurant_id") REFERENCES "public"."menus"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."menu_products"
    ADD CONSTRAINT "menu_products_product_id_restaurant_id_fkey" FOREIGN KEY ("product_id", "restaurant_id") REFERENCES "public"."products"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."menu_slug_history"
    ADD CONSTRAINT "menu_slug_history_menu_id_restaurant_id_fkey" FOREIGN KEY ("menu_id", "restaurant_id") REFERENCES "public"."menus"("id", "restaurant_id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."menus"
    ADD CONSTRAINT "menus_restaurant_id_fkey" FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."product_comments"
    ADD CONSTRAINT "product_comments_product_id_restaurant_id_fkey" FOREIGN KEY ("product_id", "restaurant_id") REFERENCES "public"."products"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_comments"
    ADD CONSTRAINT "product_comments_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."customer_profiles"("user_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_dietary_characteristics"
    ADD CONSTRAINT "product_dietary_characteristics_dietary_characteristic_id_fkey" FOREIGN KEY ("dietary_characteristic_id") REFERENCES "public"."dietary_characteristics"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."product_dietary_characteristics"
    ADD CONSTRAINT "product_dietary_characteristics_product_id_restaurant_id_fkey" FOREIGN KEY ("product_id", "restaurant_id") REFERENCES "public"."products"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_likes"
    ADD CONSTRAINT "product_likes_product_id_restaurant_id_fkey" FOREIGN KEY ("product_id", "restaurant_id") REFERENCES "public"."products"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_likes"
    ADD CONSTRAINT "product_likes_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."customer_profiles"("user_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_media"
    ADD CONSTRAINT "product_media_product_id_restaurant_id_fkey" FOREIGN KEY ("product_id", "restaurant_id") REFERENCES "public"."products"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_prices"
    ADD CONSTRAINT "product_prices_menu_id_product_id_restaurant_id_fkey" FOREIGN KEY ("menu_id", "product_id", "restaurant_id") REFERENCES "public"."menu_products"("menu_id", "product_id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_prices"
    ADD CONSTRAINT "product_prices_product_id_restaurant_id_fkey" FOREIGN KEY ("product_id", "restaurant_id") REFERENCES "public"."products"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_prices"
    ADD CONSTRAINT "product_prices_unit_id_menu_id_restaurant_id_fkey" FOREIGN KEY ("unit_id", "menu_id", "restaurant_id") REFERENCES "public"."unit_menus"("unit_id", "menu_id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_prices"
    ADD CONSTRAINT "product_prices_variant_id_product_id_restaurant_id_fkey" FOREIGN KEY ("variant_id", "product_id", "restaurant_id") REFERENCES "public"."product_variants"("id", "product_id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_slug_history"
    ADD CONSTRAINT "product_slug_history_product_id_restaurant_id_fkey" FOREIGN KEY ("product_id", "restaurant_id") REFERENCES "public"."products"("id", "restaurant_id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."product_variants"
    ADD CONSTRAINT "product_variants_product_id_restaurant_id_fkey" FOREIGN KEY ("product_id", "restaurant_id") REFERENCES "public"."products"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_restaurant_id_fkey" FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_id_fkey" FOREIGN KEY ("id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."restaurant_admin_units"
    ADD CONSTRAINT "restaurant_admin_units_unit_id_restaurant_id_fkey" FOREIGN KEY ("unit_id", "restaurant_id") REFERENCES "public"."restaurant_units"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."restaurant_admin_units"
    ADD CONSTRAINT "restaurant_admin_units_user_id_restaurant_id_fkey" FOREIGN KEY ("user_id", "restaurant_id") REFERENCES "public"."restaurant_admins"("user_id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."restaurant_admins"
    ADD CONSTRAINT "restaurant_admins_restaurant_id_fkey" FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."restaurant_admins"
    ADD CONSTRAINT "restaurant_admins_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."restaurant_cuisines"
    ADD CONSTRAINT "restaurant_cuisines_cuisine_type_id_fkey" FOREIGN KEY ("cuisine_type_id") REFERENCES "public"."cuisine_types"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."restaurant_cuisines"
    ADD CONSTRAINT "restaurant_cuisines_restaurant_id_fkey" FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."restaurant_features"
    ADD CONSTRAINT "restaurant_features_feature_key_fkey" FOREIGN KEY ("feature_key") REFERENCES "public"."features"("key") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."restaurant_features"
    ADD CONSTRAINT "restaurant_features_restaurant_id_fkey" FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."restaurant_slug_history"
    ADD CONSTRAINT "restaurant_slug_history_restaurant_id_fkey" FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."restaurant_unit_hours"
    ADD CONSTRAINT "restaurant_unit_hours_unit_id_restaurant_id_fkey" FOREIGN KEY ("unit_id", "restaurant_id") REFERENCES "public"."restaurant_units"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."restaurant_unit_slug_history"
    ADD CONSTRAINT "restaurant_unit_slug_history_unit_id_restaurant_id_fkey" FOREIGN KEY ("unit_id", "restaurant_id") REFERENCES "public"."restaurant_units"("id", "restaurant_id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."restaurant_units"
    ADD CONSTRAINT "restaurant_units_restaurant_id_fkey" FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."unit_menu_product_availability"
    ADD CONSTRAINT "unit_menu_product_availabilit_menu_id_product_id_restauran_fkey" FOREIGN KEY ("menu_id", "product_id", "restaurant_id") REFERENCES "public"."menu_products"("menu_id", "product_id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."unit_menu_product_availability"
    ADD CONSTRAINT "unit_menu_product_availabilit_unit_id_menu_id_restaurant_i_fkey" FOREIGN KEY ("unit_id", "menu_id", "restaurant_id") REFERENCES "public"."unit_menus"("unit_id", "menu_id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."unit_menus"
    ADD CONSTRAINT "unit_menus_menu_id_restaurant_id_fkey" FOREIGN KEY ("menu_id", "restaurant_id") REFERENCES "public"."menus"("id", "restaurant_id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."unit_menus"
    ADD CONSTRAINT "unit_menus_unit_id_restaurant_id_fkey" FOREIGN KEY ("unit_id", "restaurant_id") REFERENCES "public"."restaurant_units"("id", "restaurant_id") ON DELETE CASCADE;



CREATE POLICY "admin_units_read" ON "public"."restaurant_admin_units" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR ("user_id" = ( SELECT "auth"."uid"() AS "uid"))));



CREATE POLICY "admin_units_super_admin" ON "public"."restaurant_admin_units" TO "authenticated" USING (( SELECT "private"."is_super_admin"() AS "is_super_admin")) WITH CHECK (( SELECT "private"."is_super_admin"() AS "is_super_admin"));



CREATE POLICY "admins_read" ON "public"."restaurant_admins" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR ("user_id" = ( SELECT "auth"."uid"() AS "uid"))));



CREATE POLICY "admins_super_admin" ON "public"."restaurant_admins" TO "authenticated" USING (( SELECT "private"."is_super_admin"() AS "is_super_admin")) WITH CHECK (( SELECT "private"."is_super_admin"() AS "is_super_admin"));



ALTER TABLE "public"."analytics_daily" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "analytics_daily_read" ON "public"."analytics_daily" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR (("unit_id" IS NOT NULL) AND "private"."can_manage_unit"("unit_id")) OR (("unit_id" IS NULL) AND "private"."can_manage_shared_content"("restaurant_id"))));



ALTER TABLE "public"."analytics_events" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "categories_manage" ON "public"."menu_categories" TO "authenticated" USING ("private"."can_manage_shared_content"("restaurant_id")) WITH CHECK ("private"."can_manage_shared_content"("restaurant_id"));



CREATE POLICY "categories_read" ON "public"."menu_categories" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



CREATE POLICY "category_products_manage" ON "public"."menu_category_products" TO "authenticated" USING ("private"."can_manage_shared_content"("restaurant_id")) WITH CHECK ("private"."can_manage_shared_content"("restaurant_id"));



CREATE POLICY "category_products_read" ON "public"."menu_category_products" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



CREATE POLICY "category_slug_history_read" ON "public"."menu_category_slug_history" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



CREATE POLICY "comments_delete" ON "public"."product_comments" FOR DELETE TO "authenticated" USING ((("user_id" = ( SELECT "auth"."uid"() AS "uid")) OR "private"."can_manage_shared_content"("restaurant_id")));



CREATE POLICY "comments_insert" ON "public"."product_comments" FOR INSERT TO "authenticated" WITH CHECK ((("user_id" = ( SELECT "auth"."uid"() AS "uid")) AND "private"."public_engagement_product"("restaurant_id", "product_id")));



CREATE POLICY "comments_read" ON "public"."product_comments" FOR SELECT TO "authenticated" USING ((("user_id" = ( SELECT "auth"."uid"() AS "uid")) OR "private"."can_manage_shared_content"("restaurant_id")));



ALTER TABLE "public"."cuisine_types" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "cuisine_types_manage" ON "public"."cuisine_types" TO "authenticated" USING (( SELECT "private"."is_super_admin"() AS "is_super_admin")) WITH CHECK (( SELECT "private"."is_super_admin"() AS "is_super_admin"));



CREATE POLICY "cuisine_types_read" ON "public"."cuisine_types" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "active"));



ALTER TABLE "public"."customer_profiles" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "customer_profiles_create_own" ON "public"."customer_profiles" FOR INSERT TO "authenticated" WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "customer_profiles_read_own" ON "public"."customer_profiles" FOR SELECT TO "authenticated" USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "customer_profiles_update_own" ON "public"."customer_profiles" FOR UPDATE TO "authenticated" USING (("user_id" = ( SELECT "auth"."uid"() AS "uid"))) WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



ALTER TABLE "public"."dietary_characteristics" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "dietary_characteristics_manage" ON "public"."dietary_characteristics" TO "authenticated" USING (( SELECT "private"."is_super_admin"() AS "is_super_admin")) WITH CHECK (( SELECT "private"."is_super_admin"() AS "is_super_admin"));



CREATE POLICY "dietary_characteristics_read" ON "public"."dietary_characteristics" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "active"));



CREATE POLICY "dietary_product_manage" ON "public"."product_dietary_characteristics" TO "authenticated" USING ("private"."can_manage_shared_content"("restaurant_id")) WITH CHECK ("private"."can_manage_shared_content"("restaurant_id"));



CREATE POLICY "dietary_product_read" ON "public"."product_dietary_characteristics" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



ALTER TABLE "public"."features" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "features_read" ON "public"."features" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR (EXISTS ( SELECT 1
   FROM "public"."restaurant_admins"
  WHERE ("restaurant_admins"."user_id" = ( SELECT "auth"."uid"() AS "uid"))))));



CREATE POLICY "likes_own_delete" ON "public"."product_likes" FOR DELETE TO "authenticated" USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "likes_own_insert" ON "public"."product_likes" FOR INSERT TO "authenticated" WITH CHECK ((("user_id" = ( SELECT "auth"."uid"() AS "uid")) AND "private"."public_engagement_product"("restaurant_id", "product_id")));



CREATE POLICY "likes_own_read" ON "public"."product_likes" FOR SELECT TO "authenticated" USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "media_limits_manage" ON "public"."platform_media_limits" FOR UPDATE TO "authenticated" USING (( SELECT "private"."is_super_admin"() AS "is_super_admin")) WITH CHECK (( SELECT "private"."is_super_admin"() AS "is_super_admin"));



CREATE POLICY "media_limits_read" ON "public"."platform_media_limits" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR (EXISTS ( SELECT 1
   FROM "public"."restaurant_admins"
  WHERE ("restaurant_admins"."user_id" = ( SELECT "auth"."uid"() AS "uid"))))));



ALTER TABLE "public"."menu_categories" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."menu_category_products" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."menu_category_slug_history" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."menu_hours" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "menu_hours_manage" ON "public"."menu_hours" TO "authenticated" USING ("private"."can_manage_shared_content"("restaurant_id")) WITH CHECK ("private"."can_manage_shared_content"("restaurant_id"));



CREATE POLICY "menu_hours_read" ON "public"."menu_hours" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



ALTER TABLE "public"."menu_products" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "menu_products_manage" ON "public"."menu_products" TO "authenticated" USING ("private"."can_manage_shared_content"("restaurant_id")) WITH CHECK ("private"."can_manage_shared_content"("restaurant_id"));



CREATE POLICY "menu_products_read" ON "public"."menu_products" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



ALTER TABLE "public"."menu_slug_history" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "menu_slug_history_read" ON "public"."menu_slug_history" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



ALTER TABLE "public"."menus" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "menus_manage" ON "public"."menus" TO "authenticated" USING ("private"."can_manage_shared_content"("restaurant_id")) WITH CHECK ("private"."can_manage_shared_content"("restaurant_id"));



CREATE POLICY "menus_read" ON "public"."menus" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



ALTER TABLE "public"."platform_media_limits" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "prices_manage" ON "public"."product_prices" TO "authenticated" USING (((("unit_id" IS NULL) AND "private"."can_manage_shared_content"("restaurant_id")) OR (("unit_id" IS NOT NULL) AND "private"."can_manage_unit"("unit_id")))) WITH CHECK (((("unit_id" IS NULL) AND "private"."can_manage_shared_content"("restaurant_id")) OR (("unit_id" IS NOT NULL) AND "private"."can_manage_unit"("unit_id"))));



CREATE POLICY "prices_read" ON "public"."product_prices" FOR SELECT TO "authenticated" USING (((("unit_id" IS NULL) AND (( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id"))) OR (("unit_id" IS NOT NULL) AND "private"."can_manage_unit"("unit_id"))));



CREATE POLICY "product_availability_scope" ON "public"."unit_menu_product_availability" TO "authenticated" USING ("private"."can_manage_unit"("unit_id")) WITH CHECK ("private"."can_manage_unit"("unit_id"));



ALTER TABLE "public"."product_comments" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."product_dietary_characteristics" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."product_likes" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."product_media" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "product_media_manage" ON "public"."product_media" TO "authenticated" USING ("private"."can_manage_shared_content"("restaurant_id")) WITH CHECK ("private"."can_manage_shared_content"("restaurant_id"));



CREATE POLICY "product_media_read" ON "public"."product_media" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



ALTER TABLE "public"."product_prices" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."product_slug_history" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "product_slug_history_read" ON "public"."product_slug_history" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



ALTER TABLE "public"."product_variants" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."products" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "products_manage" ON "public"."products" TO "authenticated" USING ("private"."can_manage_shared_content"("restaurant_id")) WITH CHECK ("private"."can_manage_shared_content"("restaurant_id"));



CREATE POLICY "products_read" ON "public"."products" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



ALTER TABLE "public"."profiles" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "profiles_read" ON "public"."profiles" FOR SELECT TO "authenticated" USING ((("id" = ( SELECT "auth"."uid"() AS "uid")) OR ( SELECT "private"."is_super_admin"() AS "is_super_admin")));



CREATE POLICY "profiles_super_admin_update" ON "public"."profiles" FOR UPDATE TO "authenticated" USING (( SELECT "private"."is_super_admin"() AS "is_super_admin")) WITH CHECK (( SELECT "private"."is_super_admin"() AS "is_super_admin"));



ALTER TABLE "public"."restaurant_admin_units" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."restaurant_admins" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."restaurant_cuisines" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "restaurant_cuisines_manage" ON "public"."restaurant_cuisines" TO "authenticated" USING ("private"."can_manage_shared_content"("restaurant_id")) WITH CHECK ("private"."can_manage_shared_content"("restaurant_id"));



CREATE POLICY "restaurant_cuisines_read" ON "public"."restaurant_cuisines" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



ALTER TABLE "public"."restaurant_features" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "restaurant_features_manage" ON "public"."restaurant_features" TO "authenticated" USING (( SELECT "private"."is_super_admin"() AS "is_super_admin")) WITH CHECK (( SELECT "private"."is_super_admin"() AS "is_super_admin"));



CREATE POLICY "restaurant_features_read" ON "public"."restaurant_features" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



ALTER TABLE "public"."restaurant_slug_history" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."restaurant_unit_hours" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."restaurant_unit_slug_history" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."restaurant_units" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."restaurants" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "restaurants_create" ON "public"."restaurants" FOR INSERT TO "authenticated" WITH CHECK (( SELECT "private"."is_super_admin"() AS "is_super_admin"));



CREATE POLICY "restaurants_read" ON "public"."restaurants" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("id")));



CREATE POLICY "restaurants_update" ON "public"."restaurants" FOR UPDATE TO "authenticated" USING ("private"."can_manage_shared_content"("id")) WITH CHECK ("private"."can_manage_shared_content"("id"));



CREATE POLICY "slug_history_read" ON "public"."restaurant_slug_history" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));



CREATE POLICY "unit_hours_scope" ON "public"."restaurant_unit_hours" TO "authenticated" USING ("private"."can_manage_unit"("unit_id")) WITH CHECK ("private"."can_manage_unit"("unit_id"));



ALTER TABLE "public"."unit_menu_product_availability" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."unit_menus" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "unit_menus_scope" ON "public"."unit_menus" TO "authenticated" USING ("private"."can_manage_unit"("unit_id")) WITH CHECK ("private"."can_manage_unit"("unit_id"));



CREATE POLICY "unit_slug_history_read" ON "public"."restaurant_unit_slug_history" FOR SELECT TO "authenticated" USING ("private"."can_manage_unit"("unit_id"));



CREATE POLICY "units_create" ON "public"."restaurant_units" FOR INSERT TO "authenticated" WITH CHECK (( SELECT "private"."is_super_admin"() AS "is_super_admin"));



CREATE POLICY "units_read" ON "public"."restaurant_units" FOR SELECT TO "authenticated" USING ("private"."can_manage_unit"("id"));



CREATE POLICY "units_update" ON "public"."restaurant_units" FOR UPDATE TO "authenticated" USING ("private"."can_manage_unit"("id")) WITH CHECK ("private"."can_manage_unit"("id"));



CREATE POLICY "variants_manage" ON "public"."product_variants" TO "authenticated" USING ("private"."can_manage_shared_content"("restaurant_id")) WITH CHECK ("private"."can_manage_shared_content"("restaurant_id"));



CREATE POLICY "variants_read" ON "public"."product_variants" FOR SELECT TO "authenticated" USING ((( SELECT "private"."is_super_admin"() AS "is_super_admin") OR "private"."is_brand_admin"("restaurant_id")));










-- Clear privileges inherited from Supabase default grants before restoring the app ACLs.
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.aggregate_analytics_duration() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.aggregate_analytics_event() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.assert_published_menu(target_menu uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.assert_published_product(target_product uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.can_manage_shared_content(target_restaurant uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.can_manage_unit(target_unit uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.check_media_limits() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.clear_product_prices() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.create_menu_highlights() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.enforce_published_menu() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.enforce_published_product() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.ensure_highlight_category(target_menu uuid, target_brand uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.handle_new_user() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.is_brand_admin(target_restaurant uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.is_registered_asset(bucket text, object_path text) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.is_super_admin() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.lock_highlight_changes() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.protect_highlight_category() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.protect_media_file_fields() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.protect_restaurant_fields() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.protect_unit_fields() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.public_engagement_product(target_brand uuid, target_product uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.register_catalog_slug() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.register_restaurant_slug() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.remove_uncategorized_menu_product() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.require_product_prices_enabled() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.set_comment_author() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.set_updated_at() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.storage_brand_id(object_name text) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.validate_category_tree() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION private.verify_product_original() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.analytics_report(start_day date, end_day date, target_restaurant uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.assign_product_category(target_product uuid, target_category uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.assign_restaurant_admin(target_user uuid, target_restaurant uuid, target_units uuid[], shared_content boolean) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.ensure_customer_profile() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.platform_storage_usage() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.product_engagement_totals(target_brand uuid, target_products uuid[]) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.record_analytics_page(event_id uuid, target_restaurant uuid, target_unit uuid, target_menu uuid, target_category uuid, target_product uuid, visitor_device public.analytics_device, source_host text) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.record_feed_event(event_id uuid, target_restaurant uuid, target_unit uuid, target_menu uuid, target_category uuid, target_product uuid, visitor_device public.analytics_device, source_host text, focus_duration_ms bigint) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.record_product_page_focus(event_id uuid, target_restaurant uuid, target_unit uuid, target_menu uuid, target_category uuid, target_product uuid, visitor_device public.analytics_device, source_host text, focus_duration_ms bigint) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.replace_brand_cuisines(target_restaurant uuid, target_ids uuid[]) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.replace_menu_highlights(target_menu uuid, target_products uuid[]) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.replace_product_dietary(target_product uuid, target_ids uuid[]) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.save_product_variant(target_product uuid, target_variant uuid, variant_name text, variant_order integer, variant_amount bigint) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.set_product_cover(target_product uuid, target_media uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.set_product_pricing(target_product uuid, provide_prices boolean, product_amount bigint, variant_amounts jsonb) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.analytics_daily FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.analytics_events FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.cuisine_types FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.customer_profiles FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.dietary_characteristics FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.features FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.menu_categories FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.menu_category_products FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.menu_category_slug_history FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.menu_hours FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.menu_products FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.menu_slug_history FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.menus FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.platform_media_limits FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.product_comments FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.product_dietary_characteristics FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.product_likes FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.product_media FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.product_prices FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.product_slug_history FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.product_variants FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.products FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.profiles FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.restaurant_admin_units FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.restaurant_admins FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.restaurant_cuisines FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.restaurant_features FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.restaurant_slug_history FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.restaurant_unit_hours FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.restaurant_unit_slug_history FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.restaurant_units FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.restaurants FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.unit_menu_product_availability FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE public.unit_menus FROM PUBLIC, anon, authenticated, service_role;

GRANT USAGE ON SCHEMA "private" TO "authenticated";
GRANT USAGE ON SCHEMA "private" TO "service_role";














































































































































































REVOKE ALL ON FUNCTION "private"."aggregate_analytics_duration"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."aggregate_analytics_event"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."assert_published_menu"("target_menu" "uuid") FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."assert_published_product"("target_product" "uuid") FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."can_manage_shared_content"("target_restaurant" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "private"."can_manage_shared_content"("target_restaurant" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "private"."can_manage_shared_content"("target_restaurant" "uuid") TO "service_role";



REVOKE ALL ON FUNCTION "private"."can_manage_unit"("target_unit" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "private"."can_manage_unit"("target_unit" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "private"."can_manage_unit"("target_unit" "uuid") TO "service_role";



REVOKE ALL ON FUNCTION "private"."check_media_limits"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."clear_product_prices"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."create_menu_highlights"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."enforce_published_menu"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."enforce_published_product"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."ensure_highlight_category"("target_menu" "uuid", "target_brand" "uuid") FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."handle_new_user"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."is_brand_admin"("target_restaurant" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "private"."is_brand_admin"("target_restaurant" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "private"."is_brand_admin"("target_restaurant" "uuid") TO "service_role";



REVOKE ALL ON FUNCTION "private"."is_registered_asset"("bucket" "text", "object_path" "text") FROM PUBLIC;
GRANT ALL ON FUNCTION "private"."is_registered_asset"("bucket" "text", "object_path" "text") TO "authenticated";



REVOKE ALL ON FUNCTION "private"."is_super_admin"() FROM PUBLIC;
GRANT ALL ON FUNCTION "private"."is_super_admin"() TO "authenticated";
GRANT ALL ON FUNCTION "private"."is_super_admin"() TO "service_role";



REVOKE ALL ON FUNCTION "private"."lock_highlight_changes"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."protect_highlight_category"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."protect_media_file_fields"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."protect_restaurant_fields"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."protect_unit_fields"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."public_engagement_product"("target_brand" "uuid", "target_product" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "private"."public_engagement_product"("target_brand" "uuid", "target_product" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "private"."public_engagement_product"("target_brand" "uuid", "target_product" "uuid") TO "service_role";



REVOKE ALL ON FUNCTION "private"."register_catalog_slug"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."register_restaurant_slug"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."require_product_prices_enabled"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."set_comment_author"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."set_updated_at"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."storage_brand_id"("object_name" "text") FROM PUBLIC;
GRANT ALL ON FUNCTION "private"."storage_brand_id"("object_name" "text") TO "authenticated";
GRANT ALL ON FUNCTION "private"."storage_brand_id"("object_name" "text") TO "service_role";



REVOKE ALL ON FUNCTION "private"."validate_category_tree"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "private"."verify_product_original"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "public"."analytics_report"("start_day" "date", "end_day" "date", "target_restaurant" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."analytics_report"("start_day" "date", "end_day" "date", "target_restaurant" "uuid") TO "service_role";
GRANT ALL ON FUNCTION "public"."analytics_report"("start_day" "date", "end_day" "date", "target_restaurant" "uuid") TO "authenticated";



REVOKE ALL ON FUNCTION "public"."assign_product_category"("target_product" "uuid", "target_category" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."assign_product_category"("target_product" "uuid", "target_category" "uuid") TO "service_role";
GRANT ALL ON FUNCTION "public"."assign_product_category"("target_product" "uuid", "target_category" "uuid") TO "authenticated";



REVOKE ALL ON FUNCTION "public"."assign_restaurant_admin"("target_user" "uuid", "target_restaurant" "uuid", "target_units" "uuid"[], "shared_content" boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."assign_restaurant_admin"("target_user" "uuid", "target_restaurant" "uuid", "target_units" "uuid"[], "shared_content" boolean) TO "service_role";
GRANT ALL ON FUNCTION "public"."assign_restaurant_admin"("target_user" "uuid", "target_restaurant" "uuid", "target_units" "uuid"[], "shared_content" boolean) TO "authenticated";



REVOKE ALL ON FUNCTION "public"."ensure_customer_profile"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."ensure_customer_profile"() TO "service_role";
GRANT ALL ON FUNCTION "public"."ensure_customer_profile"() TO "authenticated";



REVOKE ALL ON FUNCTION "public"."platform_storage_usage"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."platform_storage_usage"() TO "service_role";
GRANT ALL ON FUNCTION "public"."platform_storage_usage"() TO "authenticated";



REVOKE ALL ON FUNCTION "public"."product_engagement_totals"("target_brand" "uuid", "target_products" "uuid"[]) FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."product_engagement_totals"("target_brand" "uuid", "target_products" "uuid"[]) TO "service_role";



REVOKE ALL ON FUNCTION "public"."record_analytics_page"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."record_analytics_page"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text") TO "service_role";



REVOKE ALL ON FUNCTION "public"."record_feed_event"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text", "focus_duration_ms" bigint) FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."record_feed_event"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text", "focus_duration_ms" bigint) TO "service_role";



REVOKE ALL ON FUNCTION "public"."record_product_page_focus"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text", "focus_duration_ms" bigint) FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."record_product_page_focus"("event_id" "uuid", "target_restaurant" "uuid", "target_unit" "uuid", "target_menu" "uuid", "target_category" "uuid", "target_product" "uuid", "visitor_device" "public"."analytics_device", "source_host" "text", "focus_duration_ms" bigint) TO "service_role";



REVOKE ALL ON FUNCTION "public"."replace_brand_cuisines"("target_restaurant" "uuid", "target_ids" "uuid"[]) FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."replace_brand_cuisines"("target_restaurant" "uuid", "target_ids" "uuid"[]) TO "service_role";
GRANT ALL ON FUNCTION "public"."replace_brand_cuisines"("target_restaurant" "uuid", "target_ids" "uuid"[]) TO "authenticated";



REVOKE ALL ON FUNCTION "public"."replace_menu_highlights"("target_menu" "uuid", "target_products" "uuid"[]) FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."replace_menu_highlights"("target_menu" "uuid", "target_products" "uuid"[]) TO "service_role";
GRANT ALL ON FUNCTION "public"."replace_menu_highlights"("target_menu" "uuid", "target_products" "uuid"[]) TO "authenticated";



REVOKE ALL ON FUNCTION "public"."replace_product_dietary"("target_product" "uuid", "target_ids" "uuid"[]) FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."replace_product_dietary"("target_product" "uuid", "target_ids" "uuid"[]) TO "service_role";
GRANT ALL ON FUNCTION "public"."replace_product_dietary"("target_product" "uuid", "target_ids" "uuid"[]) TO "authenticated";



REVOKE ALL ON FUNCTION "public"."save_product_variant"("target_product" "uuid", "target_variant" "uuid", "variant_name" "text", "variant_order" integer, "variant_amount" bigint) FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."save_product_variant"("target_product" "uuid", "target_variant" "uuid", "variant_name" "text", "variant_order" integer, "variant_amount" bigint) TO "service_role";
GRANT ALL ON FUNCTION "public"."save_product_variant"("target_product" "uuid", "target_variant" "uuid", "variant_name" "text", "variant_order" integer, "variant_amount" bigint) TO "authenticated";



REVOKE ALL ON FUNCTION "public"."set_product_cover"("target_product" "uuid", "target_media" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."set_product_cover"("target_product" "uuid", "target_media" "uuid") TO "service_role";
GRANT ALL ON FUNCTION "public"."set_product_cover"("target_product" "uuid", "target_media" "uuid") TO "authenticated";



REVOKE ALL ON FUNCTION "public"."set_product_pricing"("target_product" "uuid", "provide_prices" boolean, "product_amount" bigint, "variant_amounts" "jsonb") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."set_product_pricing"("target_product" "uuid", "provide_prices" boolean, "product_amount" bigint, "variant_amounts" "jsonb") TO "service_role";
GRANT ALL ON FUNCTION "public"."set_product_pricing"("target_product" "uuid", "provide_prices" boolean, "product_amount" bigint, "variant_amounts" "jsonb") TO "authenticated";
























GRANT ALL ON TABLE "public"."analytics_daily" TO "service_role";
GRANT SELECT ON TABLE "public"."analytics_daily" TO "authenticated";



GRANT ALL ON TABLE "public"."analytics_events" TO "service_role";



GRANT ALL ON TABLE "public"."cuisine_types" TO "service_role";
GRANT SELECT,INSERT,UPDATE ON TABLE "public"."cuisine_types" TO "authenticated";



GRANT ALL ON TABLE "public"."customer_profiles" TO "service_role";
GRANT SELECT,INSERT ON TABLE "public"."customer_profiles" TO "authenticated";



GRANT UPDATE("display_name") ON TABLE "public"."customer_profiles" TO "authenticated";



GRANT ALL ON TABLE "public"."dietary_characteristics" TO "service_role";
GRANT SELECT,INSERT,UPDATE ON TABLE "public"."dietary_characteristics" TO "authenticated";



GRANT ALL ON TABLE "public"."features" TO "service_role";
GRANT SELECT ON TABLE "public"."features" TO "authenticated";



GRANT ALL ON TABLE "public"."menu_categories" TO "service_role";
GRANT SELECT,INSERT,UPDATE ON TABLE "public"."menu_categories" TO "authenticated";



GRANT ALL ON TABLE "public"."menu_category_products" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."menu_category_products" TO "authenticated";



GRANT ALL ON TABLE "public"."menu_category_slug_history" TO "service_role";
GRANT SELECT ON TABLE "public"."menu_category_slug_history" TO "authenticated";



GRANT ALL ON TABLE "public"."menu_hours" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."menu_hours" TO "authenticated";



GRANT ALL ON TABLE "public"."menu_products" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."menu_products" TO "authenticated";



GRANT ALL ON TABLE "public"."menu_slug_history" TO "service_role";
GRANT SELECT ON TABLE "public"."menu_slug_history" TO "authenticated";



GRANT ALL ON TABLE "public"."menus" TO "service_role";
GRANT SELECT,INSERT,UPDATE ON TABLE "public"."menus" TO "authenticated";



GRANT ALL ON TABLE "public"."platform_media_limits" TO "service_role";
GRANT SELECT,UPDATE ON TABLE "public"."platform_media_limits" TO "authenticated";



GRANT ALL ON TABLE "public"."product_comments" TO "service_role";
GRANT SELECT,DELETE ON TABLE "public"."product_comments" TO "authenticated";



GRANT INSERT("restaurant_id") ON TABLE "public"."product_comments" TO "authenticated";



GRANT INSERT("product_id") ON TABLE "public"."product_comments" TO "authenticated";



GRANT INSERT("body") ON TABLE "public"."product_comments" TO "authenticated";



GRANT ALL ON TABLE "public"."product_dietary_characteristics" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."product_dietary_characteristics" TO "authenticated";



GRANT ALL ON TABLE "public"."product_likes" TO "service_role";
GRANT SELECT,DELETE ON TABLE "public"."product_likes" TO "authenticated";



GRANT INSERT("restaurant_id") ON TABLE "public"."product_likes" TO "authenticated";



GRANT INSERT("product_id") ON TABLE "public"."product_likes" TO "authenticated";



GRANT ALL ON TABLE "public"."product_media" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."product_media" TO "authenticated";



GRANT ALL ON TABLE "public"."product_prices" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."product_prices" TO "authenticated";



GRANT ALL ON TABLE "public"."product_slug_history" TO "service_role";
GRANT SELECT ON TABLE "public"."product_slug_history" TO "authenticated";



GRANT ALL ON TABLE "public"."product_variants" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."product_variants" TO "authenticated";



GRANT ALL ON TABLE "public"."products" TO "service_role";
GRANT SELECT,INSERT,UPDATE ON TABLE "public"."products" TO "authenticated";



GRANT ALL ON TABLE "public"."profiles" TO "service_role";
GRANT SELECT,UPDATE ON TABLE "public"."profiles" TO "authenticated";



GRANT ALL ON TABLE "public"."restaurant_admin_units" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."restaurant_admin_units" TO "authenticated";



GRANT ALL ON TABLE "public"."restaurant_admins" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."restaurant_admins" TO "authenticated";



GRANT ALL ON TABLE "public"."restaurant_cuisines" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."restaurant_cuisines" TO "authenticated";



GRANT ALL ON TABLE "public"."restaurant_features" TO "service_role";
GRANT SELECT,INSERT,UPDATE ON TABLE "public"."restaurant_features" TO "authenticated";



GRANT ALL ON TABLE "public"."restaurant_slug_history" TO "service_role";
GRANT SELECT ON TABLE "public"."restaurant_slug_history" TO "authenticated";



GRANT ALL ON TABLE "public"."restaurant_unit_hours" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."restaurant_unit_hours" TO "authenticated";



GRANT ALL ON TABLE "public"."restaurant_unit_slug_history" TO "service_role";
GRANT SELECT ON TABLE "public"."restaurant_unit_slug_history" TO "authenticated";



GRANT ALL ON TABLE "public"."restaurant_units" TO "service_role";
GRANT SELECT,INSERT,UPDATE ON TABLE "public"."restaurant_units" TO "authenticated";



GRANT ALL ON TABLE "public"."restaurants" TO "service_role";
GRANT SELECT,INSERT,UPDATE ON TABLE "public"."restaurants" TO "authenticated";



GRANT ALL ON TABLE "public"."unit_menu_product_availability" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."unit_menu_product_availability" TO "authenticated";



GRANT ALL ON TABLE "public"."unit_menus" TO "service_role";
GRANT SELECT,INSERT,UPDATE ON TABLE "public"."unit_menus" TO "authenticated";





















































--
-- Dumped schema changes for auth and storage
--

CREATE OR REPLACE TRIGGER "on_auth_user_created" AFTER INSERT ON "auth"."users" FOR EACH ROW EXECUTE FUNCTION "private"."handle_new_user"();



CREATE POLICY "restaurant_assets_delete" ON "storage"."objects" FOR DELETE TO "authenticated" USING ((("bucket_id" = ANY (ARRAY['restaurant-assets'::"text", 'menu-media-originals'::"text"])) AND "private"."can_manage_shared_content"("private"."storage_brand_id"("name")) AND (NOT "private"."is_registered_asset"("bucket_id", "name"))));



CREATE POLICY "restaurant_assets_insert" ON "storage"."objects" FOR INSERT TO "authenticated" WITH CHECK ((("bucket_id" = ANY (ARRAY['restaurant-assets'::"text", 'menu-media-originals'::"text"])) AND "private"."can_manage_shared_content"("private"."storage_brand_id"("name"))));



CREATE POLICY "restaurant_assets_read" ON "storage"."objects" FOR SELECT TO "authenticated" USING ((("bucket_id" = ANY (ARRAY['restaurant-assets'::"text", 'menu-media-originals'::"text"])) AND "private"."can_manage_shared_content"("private"."storage_brand_id"("name"))));



CREATE POLICY "restaurant_assets_update" ON "storage"."objects" FOR UPDATE TO "authenticated" USING ((("bucket_id" = ANY (ARRAY['restaurant-assets'::"text", 'menu-media-originals'::"text"])) AND "private"."can_manage_shared_content"("private"."storage_brand_id"("name")) AND (NOT "private"."is_registered_asset"("bucket_id", "name")))) WITH CHECK ((("bucket_id" = ANY (ARRAY['restaurant-assets'::"text", 'menu-media-originals'::"text"])) AND "private"."can_manage_shared_content"("private"."storage_brand_id"("name")) AND (NOT "private"."is_registered_asset"("bucket_id", "name"))));


-- Configurações obrigatórias da instalação inicial.
insert into public.features (key, name, is_paid)
values ('menu', 'Cardápio', false);

insert into public.platform_media_limits (
    max_photos_per_product, max_photo_bytes, max_videos_per_product, max_video_bytes
) values (8, 5000000, 3, 50000000);

insert into storage.buckets (id, name, public, allowed_mime_types)
values
    ('restaurant-assets', 'restaurant-assets', false, array['image/jpeg', 'image/png', 'image/webp']),
    ('menu-media-originals', 'menu-media-originals', false, array['image/jpeg', 'image/png', 'image/webp', 'video/mp4', 'video/webm']);

-- Inicializa os perfis das identidades de autenticação que já existirem.
insert into public.profiles (id)
select id from auth.users
on conflict (id) do nothing;

select cron.schedule('menu-app-analytics-retention', '0 * * * *',
    $$delete from public.analytics_events where occurred_at < now() - interval '30 days'$$);
