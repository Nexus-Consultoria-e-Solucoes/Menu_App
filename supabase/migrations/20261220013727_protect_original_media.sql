drop trigger enforce_product_media_limits on public.product_media;
create trigger enforce_product_media_limits before insert on public.product_media
for each row execute function private.check_media_limits();

create function private.verify_product_original()
returns trigger language plpgsql security definer set search_path = '' as $$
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

revoke all on function private.verify_product_original() from public, anon, authenticated;
create trigger verify_product_original before insert on public.product_media
for each row execute function private.verify_product_original();

create function private.is_registered_asset(bucket text, object_path text)
returns boolean language sql stable security definer set search_path = '' as $$
    select (bucket = 'menu-media-originals' and exists (select 1 from public.product_media where storage_path = object_path))
        or (bucket = 'restaurant-assets' and exists (select 1 from public.restaurants where logo_path = object_path or cover_path = object_path));
$$;

revoke all on function private.is_registered_asset(text, text) from public, anon, authenticated;
grant execute on function private.is_registered_asset(text, text) to authenticated;

drop policy restaurant_assets_update on storage.objects;
create policy restaurant_assets_update on storage.objects for update to authenticated
using (bucket_id in ('restaurant-assets', 'menu-media-originals')
    and private.can_manage_shared_content(private.storage_brand_id(name))
    and not private.is_registered_asset(bucket_id, name))
with check (bucket_id in ('restaurant-assets', 'menu-media-originals')
    and private.can_manage_shared_content(private.storage_brand_id(name))
    and not private.is_registered_asset(bucket_id, name));

drop policy restaurant_assets_delete on storage.objects;
create policy restaurant_assets_delete on storage.objects for delete to authenticated
using (bucket_id in ('restaurant-assets', 'menu-media-originals')
    and private.can_manage_shared_content(private.storage_brand_id(name))
    and not private.is_registered_asset(bucket_id, name));

create function public.platform_storage_usage()
returns table (bucket_name text, files bigint, bytes bigint)
language sql stable security definer set search_path = '' as $$
    select bucket.id, count(object.id), coalesce(sum((object.metadata->>'size')::bigint), 0)::bigint
    from storage.buckets bucket left join storage.objects object on object.bucket_id = bucket.id
    where bucket.id in ('restaurant-assets', 'menu-media-originals') and (select private.is_super_admin())
    group by bucket.id;
$$;

revoke all on function public.platform_storage_usage() from public, anon, authenticated;
grant execute on function public.platform_storage_usage() to authenticated;
