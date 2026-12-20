begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;
select plan(13);

insert into auth.users (id, email) values
    ('41000000-0000-0000-0000-000000000001', 'analytics-super@test.invalid'),
    ('41000000-0000-0000-0000-000000000002', 'analytics-admin@test.invalid');
update public.profiles set role = 'super_admin' where id = '41000000-0000-0000-0000-000000000001';
update public.profiles set role = 'admin' where id = '41000000-0000-0000-0000-000000000002';
insert into public.restaurants (id, name, slug, status) values
    ('42000000-0000-0000-0000-000000000001', 'Analytics A', 'analytics-test-a', 'active'),
    ('42000000-0000-0000-0000-000000000002', 'Analytics B', 'analytics-test-b', 'active');
insert into public.restaurant_units (id, restaurant_id, name, slug, status) values
    ('43000000-0000-0000-0000-000000000001', '42000000-0000-0000-0000-000000000001', 'Centro', 'centro', 'active'),
    ('43000000-0000-0000-0000-000000000002', '42000000-0000-0000-0000-000000000001', 'Norte', 'norte', 'active');
insert into public.restaurant_admins (user_id, restaurant_id, manage_shared_content)
values ('41000000-0000-0000-0000-000000000002', '42000000-0000-0000-0000-000000000001', false);
insert into public.restaurant_admin_units (user_id, restaurant_id, unit_id)
values ('41000000-0000-0000-0000-000000000002', '42000000-0000-0000-0000-000000000001', '43000000-0000-0000-0000-000000000001');

select ok(public.record_analytics_page('44000000-0000-0000-0000-000000000001', '42000000-0000-0000-0000-000000000001', null, null, null, null, 'mobile', 'example.org'), 'Brand page is recorded');
select ok(public.record_analytics_page('44000000-0000-0000-0000-000000000001', '42000000-0000-0000-0000-000000000001', null, null, null, null, 'mobile', 'example.org'), 'Retried event succeeds');
select is((select count(*) from public.analytics_events where restaurant_id = '42000000-0000-0000-0000-000000000001'), 1::bigint, 'Retry is deduplicated');
select is((select event_count from public.analytics_daily where restaurant_id = '42000000-0000-0000-0000-000000000001'), 1::bigint, 'Retry does not increment aggregate');
select ok(not public.record_analytics_page('44000000-0000-0000-0000-000000000002', '42000000-0000-0000-0000-000000000002', '43000000-0000-0000-0000-000000000001', null, null, null, 'desktop', null), 'Cross-brand dimensions are rejected');
select ok(public.record_analytics_page('44000000-0000-0000-0000-000000000003', '42000000-0000-0000-0000-000000000001', '43000000-0000-0000-0000-000000000001', null, null, null, 'desktop', null), 'Authorized unit page recorded');
select ok(public.record_analytics_page('44000000-0000-0000-0000-000000000004', '42000000-0000-0000-0000-000000000001', '43000000-0000-0000-0000-000000000002', null, null, null, 'desktop', null), 'Another unit page recorded');
select ok(not has_function_privilege('anon', 'public.record_analytics_page(uuid,uuid,uuid,uuid,uuid,uuid,public.analytics_device,text)', 'EXECUTE'), 'Public callers cannot bypass the collection endpoint');

insert into public.analytics_events (restaurant_id, unit_id, event_type, device, occurred_at)
values ('42000000-0000-0000-0000-000000000001', '43000000-0000-0000-0000-000000000001', 'access', 'mobile', '2020-01-01 23:30:00-03');
delete from public.analytics_events where restaurant_id = '42000000-0000-0000-0000-000000000001' and occurred_at < now() - interval '30 days';
select is((select event_count from public.analytics_daily where restaurant_id = '42000000-0000-0000-0000-000000000001' and day = '2020-01-02'), 1::bigint, 'UTC aggregate survives raw event expiration');

set local role authenticated;
set local request.jwt.claim.sub = '41000000-0000-0000-0000-000000000002';
select is((select total from public.analytics_report((now() at time zone 'UTC')::date, (now() at time zone 'UTC')::date, '42000000-0000-0000-0000-000000000001') where dimension = 'access'), 1::bigint, 'Unit admin only sees authorized unit');
reset role;
update public.restaurant_admins set manage_shared_content = true where user_id = '41000000-0000-0000-0000-000000000002';
set local role authenticated;
select is((select total from public.analytics_report((now() at time zone 'UTC')::date, (now() at time zone 'UTC')::date, '42000000-0000-0000-0000-000000000001') where dimension = 'access'), 2::bigint, 'Shared admin also sees brand page access');
select is((select total from public.analytics_report((now() at time zone 'UTC')::date, (now() at time zone 'UTC')::date, '42000000-0000-0000-0000-000000000002') where dimension = 'access'), 0::bigint, 'Other brand data is inaccessible');
set local request.jwt.claim.sub = '41000000-0000-0000-0000-000000000001';
select is((select total from public.analytics_report((now() at time zone 'UTC')::date, (now() at time zone 'UTC')::date, '42000000-0000-0000-0000-000000000001') where dimension = 'access'), 3::bigint, 'Super admin sees all brand and unit events');
reset role;

select * from finish();
rollback;
