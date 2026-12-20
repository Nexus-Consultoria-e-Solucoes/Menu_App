create table public.customer_profiles (
    user_id uuid primary key references public.profiles (id) on delete cascade,
    created_at timestamptz not null default now()
);

alter table public.customer_profiles enable row level security;
revoke all on public.customer_profiles from anon, authenticated;
grant select, insert on public.customer_profiles to authenticated;
grant all on public.customer_profiles to service_role;

create policy customer_profiles_read_own on public.customer_profiles for select to authenticated
using (user_id = (select auth.uid()));
create policy customer_profiles_create_own on public.customer_profiles for insert to authenticated
with check (user_id = (select auth.uid()));

create function public.ensure_customer_profile()
returns void
language sql security invoker set search_path = ''
as $$
    insert into public.customer_profiles (user_id)
    values ((select auth.uid()))
    on conflict (user_id) do nothing;
$$;

revoke all on function public.ensure_customer_profile() from public, anon, authenticated;
grant execute on function public.ensure_customer_profile() to authenticated;

create function public.assign_restaurant_admin(
    target_user uuid,
    target_restaurant uuid,
    target_units uuid[],
    shared_content boolean
)
returns void
language plpgsql security invoker set search_path = ''
as $$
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

revoke all on function public.assign_restaurant_admin(uuid, uuid, uuid[], boolean) from public, anon, authenticated;
grant execute on function public.assign_restaurant_admin(uuid, uuid, uuid[], boolean) to authenticated;
