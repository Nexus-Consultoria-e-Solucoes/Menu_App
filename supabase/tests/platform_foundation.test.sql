begin;

create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(12);

insert into auth.users (id, email) values
    ('00000000-0000-0000-0000-000000000001', 'super@test.invalid'),
    ('00000000-0000-0000-0000-000000000002', 'admin@test.invalid'),
    ('00000000-0000-0000-0000-000000000003', 'customer@test.invalid');

update public.profiles set role = 'super_admin' where id = '00000000-0000-0000-0000-000000000001';
update public.profiles set role = 'admin' where id = '00000000-0000-0000-0000-000000000002';

insert into public.restaurants (id, slug, name, status) values
    ('10000000-0000-0000-0000-000000000001', 'test-brand-a', 'Marca A', 'active'),
    ('10000000-0000-0000-0000-000000000002', 'test-brand-b', 'Marca B', 'active');

insert into public.restaurant_units (id, restaurant_id, slug, name, status) values
    ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'a-1', 'Unidade A1', 'active'),
    ('20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000001', 'a-2', 'Unidade A2', 'active'),
    ('20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000002', 'b-1', 'Unidade B1', 'active');

insert into public.restaurant_admins (user_id, restaurant_id, manage_shared_content)
values ('00000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000001', false);

insert into public.restaurant_admin_units (user_id, restaurant_id, unit_id)
values ('00000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001');

select is((select role::text from public.profiles where id = '00000000-0000-0000-0000-000000000003'), 'customer', 'New accounts are customers');
select is((select count(*) from public.restaurant_features where feature_key = 'menu' and enabled and restaurant_id in ('10000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002')), 2::bigint, 'Every brand receives the free menu');
select ok(not has_table_privilege('anon', 'public.restaurant_units', 'SELECT'), 'Anon has no direct catalog access');
select is((select max_photos_per_product from public.platform_media_limits), 8, 'Initial photo limit matches the specification');

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000002';

select is((select count(*) from public.restaurants), 1::bigint, 'Admin can read only their brand');
select is((select count(*) from public.restaurant_units), 1::bigint, 'Admin can read only their authorized unit');
select ok(not private.can_manage_shared_content('10000000-0000-0000-0000-000000000001'), 'Shared content requires the additional permission');

update public.restaurant_units set name = 'Unidade autorizada'
where id = '20000000-0000-0000-0000-000000000001';
select is((select name from public.restaurant_units), 'Unidade autorizada', 'Admin can edit the authorized unit');

select throws_ok(
    $$update public.restaurant_units set status = 'suspended' where id = '20000000-0000-0000-0000-000000000001'$$,
    '42501', null, 'An admin cannot suspend a unit'
);

select is((select role::text from public.profiles where id = '00000000-0000-0000-0000-000000000002'), 'admin', 'Admin has their own verified role');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000001';
select is((select count(*) from public.restaurant_units where id in ('20000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000003')), 3::bigint, 'Super admin sees all units');

update public.restaurants set slug = 'test-brand-a-renamed'
where id = '10000000-0000-0000-0000-000000000001';
select is((select count(*) from public.restaurant_slug_history where restaurant_id = '10000000-0000-0000-0000-000000000001'), 2::bigint, 'Old slugs remain registered after a change');

reset role;
select * from finish();
rollback;
