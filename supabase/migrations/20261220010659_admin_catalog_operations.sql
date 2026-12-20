create function public.set_product_pricing(
    target_product uuid,
    provide_prices boolean,
    product_amount bigint,
    variant_amounts jsonb
)
returns void
language plpgsql security invoker set search_path = ''
as $$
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

create function public.save_product_variant(
    target_product uuid,
    target_variant uuid,
    variant_name text,
    variant_order integer,
    variant_amount bigint
)
returns uuid
language plpgsql security invoker set search_path = ''
as $$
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

create function public.assign_product_category(target_product uuid, target_category uuid)
returns void
language plpgsql security invoker set search_path = ''
as $$
declare
    category public.menu_categories%rowtype;
begin
    select * into strict category from public.menu_categories where id = target_category;
    if not private.can_manage_shared_content(category.restaurant_id) then
        raise exception 'O catálogo compartilhado exige autorização específica.' using errcode = '42501';
    end if;
    insert into public.menu_products (restaurant_id, menu_id, product_id)
    values (category.restaurant_id, category.menu_id, target_product)
    on conflict (menu_id, product_id) do nothing;
    insert into public.menu_category_products (restaurant_id, menu_id, category_id, product_id)
    values (category.restaurant_id, category.menu_id, category.id, target_product)
    on conflict (category_id, product_id) do nothing;
end;
$$;

create function public.replace_product_dietary(target_product uuid, target_ids uuid[])
returns void
language plpgsql security invoker set search_path = ''
as $$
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

create function public.replace_brand_cuisines(target_restaurant uuid, target_ids uuid[])
returns void
language plpgsql security invoker set search_path = ''
as $$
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

revoke all on function public.set_product_pricing(uuid, boolean, bigint, jsonb),
    public.save_product_variant(uuid, uuid, text, integer, bigint), public.assign_product_category(uuid, uuid),
    public.replace_product_dietary(uuid, uuid[]), public.replace_brand_cuisines(uuid, uuid[]) from public, anon, authenticated;
grant execute on function public.set_product_pricing(uuid, boolean, bigint, jsonb),
    public.save_product_variant(uuid, uuid, text, integer, bigint), public.assign_product_category(uuid, uuid),
    public.replace_product_dietary(uuid, uuid[]), public.replace_brand_cuisines(uuid, uuid[]) to authenticated;
