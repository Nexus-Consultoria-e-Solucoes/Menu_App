drop trigger protect_media_processing_fields on public.product_media;
drop trigger published_product_media_data on public.product_media;
drop function private.protect_media_processing_fields();
drop table public.media_processing_jobs;

alter table public.product_media drop constraint product_media_paths_own_brand;
alter table public.product_media rename column original_path to storage_path;
alter table public.product_media drop column status, drop column optimized_path;
drop type public.media_processing_status;

alter table public.product_media add column content_type text;
update public.product_media set content_type = case lower(substring(storage_path from '\.([a-zA-Z0-9]+)$'))
    when 'jpeg' then 'image/jpeg'
    when 'jpg' then 'image/jpeg'
    when 'png' then 'image/png'
    when 'webp' then 'image/webp'
    when 'mp4' then 'video/mp4'
    when 'webm' then 'video/webm'
end;

alter table public.product_media alter column content_type set not null;
alter table public.product_media add constraint product_media_original_path_brand
check (split_part(storage_path, '/', 1) = restaurant_id::text);
alter table public.product_media add constraint product_media_allowed_format check (
    (media_type = 'photo' and content_type in ('image/jpeg', 'image/png', 'image/webp'))
    or (media_type = 'video' and content_type in ('video/mp4', 'video/webm'))
);

create or replace function private.assert_published_product(target_product uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
    product public.products%rowtype;
begin
    select * into product from public.products where id = target_product;
    if not found or product.publication_status <> 'published' then return; end if;

    if length(btrim(product.name)) = 0 or length(btrim(product.description)) = 0
        or not exists (select 1 from public.menu_category_products where product_id = target_product)
        or not exists (select 1 from public.product_media where product_id = target_product) then
        raise exception 'Um produto publicado exige nome, descrição, categoria e mídia.' using errcode = '23514';
    end if;
    if product.has_prices and (
        not exists (select 1 from public.product_prices where product_id = target_product and variant_id is null and menu_id is null and unit_id is null)
        or exists (
            select 1 from public.product_variants as variant where variant.product_id = target_product and not exists (
                select 1 from public.product_prices as price where price.product_id = target_product
                and price.variant_id = variant.id and price.menu_id is null and price.unit_id is null
            )
        )
    ) then raise exception 'Informe o preço base do produto e de todas as suas variações.' using errcode = '23514'; end if;
end;
$$;

create constraint trigger published_product_media_data after insert or update or delete on public.product_media
deferrable initially deferred for each row execute function private.enforce_published_product();

create function private.protect_media_file_fields()
returns trigger language plpgsql set search_path = '' as $$
begin
    if (new.id, new.restaurant_id, new.product_id, new.media_type, new.storage_path, new.byte_size, new.content_type)
        is distinct from (old.id, old.restaurant_id, old.product_id, old.media_type, old.storage_path, old.byte_size, old.content_type) then
        raise exception 'Os dados do arquivo original são imutáveis.' using errcode = '23514';
    end if;
    return new;
end;
$$;

create trigger protect_media_file_fields before update on public.product_media
for each row execute function private.protect_media_file_fields();
revoke all on function private.protect_media_file_fields() from public, anon, authenticated;

drop policy restaurant_assets_read on storage.objects;
create policy restaurant_assets_read on storage.objects for select to authenticated
using (bucket_id in ('restaurant-assets', 'menu-media-originals')
    and private.can_manage_shared_content(private.storage_brand_id(name)));

update storage.buckets set allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'] where id = 'restaurant-assets';
update storage.buckets set allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp', 'video/mp4', 'video/webm'] where id = 'menu-media-originals';

create function public.set_product_cover(target_product uuid, target_media uuid)
returns void language plpgsql security invoker set search_path = '' as $$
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

revoke all on function public.set_product_cover(uuid, uuid) from public, anon, authenticated;
grant execute on function public.set_product_cover(uuid, uuid) to authenticated;
