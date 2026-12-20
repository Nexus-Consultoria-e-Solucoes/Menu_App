begin;

create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;
select plan(7);

insert into auth.users (id, email) values
    ('51000000-0000-0000-0000-000000000001', 'profiles-super@test.invalid'),
    ('51000000-0000-0000-0000-000000000002', 'profiles-customer@test.invalid');
update public.profiles set role = 'super_admin' where id = '51000000-0000-0000-0000-000000000001';

insert into public.restaurants (id, slug, name, status)
values ('52000000-0000-0000-0000-000000000001', 'profiles-brand', 'Marca perfis', 'active');
insert into public.restaurant_units (id, restaurant_id, slug, name, status)
values ('53000000-0000-0000-0000-000000000001', '52000000-0000-0000-0000-000000000001', 'unidade', 'Unidade', 'active');

set local role authenticated;
set local request.jwt.claim.sub = '51000000-0000-0000-0000-000000000002';
select lives_ok('select public.ensure_customer_profile()', 'Public login can initialize the customer profile');
select is((select count(*) from public.customer_profiles), 1::bigint, 'Customer can read their own profile');
select throws_ok(
    $$insert into public.customer_profiles (user_id) values ('51000000-0000-0000-0000-000000000001')$$,
    '42501', null, 'Customer cannot create another identity profile'
);

set local request.jwt.claim.sub = '51000000-0000-0000-0000-000000000001';
select lives_ok($$select public.assign_restaurant_admin('51000000-0000-0000-0000-000000000002', '52000000-0000-0000-0000-000000000001', array['53000000-0000-0000-0000-000000000001']::uuid[], true)$$, 'Super admin can add an administration profile to an existing identity');

set local request.jwt.claim.sub = '51000000-0000-0000-0000-000000000002';
select is((select role::text from public.profiles where id = '51000000-0000-0000-0000-000000000002'), 'admin', 'Administrative permissions are stored independently');
select is((select count(*) from public.customer_profiles), 1::bigint, 'The original customer profile is preserved');
select lives_ok('select public.ensure_customer_profile()', 'Public login remains idempotent for the same administrative identity');

reset role;
select * from finish();
rollback;
