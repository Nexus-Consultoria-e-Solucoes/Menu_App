begin;

create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;
select plan(31);

insert into public.restaurants (id, slug, name, status)
values ('31000000-0000-0000-0000-000000000001', 'catalog-test', 'Catálogo', 'active');
insert into auth.users (id, email) values ('30000000-0000-0000-0000-000000000001', 'catalog-admin@test.invalid');
update public.profiles set role = 'admin' where id = '30000000-0000-0000-0000-000000000001';
insert into public.restaurant_admins (user_id, restaurant_id, manage_shared_content)
values ('30000000-0000-0000-0000-000000000001', '31000000-0000-0000-0000-000000000001', true);

insert into public.restaurant_units (id, restaurant_id, slug, name, status)
values ('32000000-0000-0000-0000-000000000001', '31000000-0000-0000-0000-000000000001', 'unidade', 'Unidade', 'active');

insert into public.menus (id, restaurant_id, slug, name)
values ('33000000-0000-0000-0000-000000000001', '31000000-0000-0000-0000-000000000001', 'almoco', 'Almoço');

insert into public.unit_menus (restaurant_id, unit_id, menu_id)
values ('31000000-0000-0000-0000-000000000001', '32000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000001');

insert into public.menu_categories (id, restaurant_id, menu_id, parent_id, slug, name) values
    ('34000000-0000-0000-0000-000000000001', '31000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000001', null, 'pratos', 'Pratos'),
    ('34000000-0000-0000-0000-000000000002', '31000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000001', '34000000-0000-0000-0000-000000000001', 'massas', 'Massas'),
    ('34000000-0000-0000-0000-000000000003', '31000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000001', '34000000-0000-0000-0000-000000000001', 'artesanais', 'Artesanais');

select is((select publication_status::text from public.menus where slug = 'almoco'), 'draft', 'Menus start as drafts');
select is((select count(*) from public.menu_categories where menu_id = '33000000-0000-0000-0000-000000000001' and not is_highlight), 3::bigint, 'Root and second-level categories are supported');
select throws_ok(
    $$insert into public.menu_categories (restaurant_id, menu_id, parent_id, slug, name) values ('31000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000001', '34000000-0000-0000-0000-000000000003', 'terceiro', 'Terceiro')$$,
    '23514', null, 'A third category level is rejected'
);
select throws_ok(
    $$update public.menu_categories set parent_id = '34000000-0000-0000-0000-000000000003' where id = '34000000-0000-0000-0000-000000000001'$$,
    '23514', null, 'A category cycle is rejected'
);
insert into public.menu_categories (id, restaurant_id, menu_id, slug, name) values
    ('34000000-0000-0000-0000-000000000004', '31000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000001', 'bebidas', 'Bebidas');
select throws_ok(
    $$update public.menu_categories set parent_id = '34000000-0000-0000-0000-000000000004' where id = '34000000-0000-0000-0000-000000000001'$$,
    '23514', null, 'Moving a category with children beneath another root is rejected'
);

insert into public.products (id, restaurant_id, slug, name, description, has_prices)
values ('35000000-0000-0000-0000-000000000001', '31000000-0000-0000-0000-000000000001', 'macarrao', 'Macarrão', 'Massa artesanal', true);

set constraints all immediate;
select throws_ok(
    $$update public.products set publication_status = 'published' where id = '35000000-0000-0000-0000-000000000001'$$,
    '23514', null, 'An incomplete product cannot be published'
);

insert into public.product_prices (restaurant_id, product_id, amount_minor)
values ('31000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', 3000);

insert into public.product_media (restaurant_id, product_id, media_type, storage_path, content_type, byte_size, is_cover)
values ('31000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', 'photo', '31000000-0000-0000-0000-000000000001/test/original.jpg', 'image/jpeg', 1000, true);

insert into public.product_variants (id, restaurant_id, product_id, name)
values ('36000000-0000-0000-0000-000000000001', '31000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', 'Grande');

select throws_ok(
    $$update public.products set publication_status = 'published' where id = '35000000-0000-0000-0000-000000000001'$$,
    '23514', null, 'A priced product cannot be published with unpriced variants'
);

insert into public.product_prices (restaurant_id, product_id, variant_id, amount_minor)
values ('31000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', '36000000-0000-0000-0000-000000000001', 4000);

update public.products set publication_status = 'published' where id = '35000000-0000-0000-0000-000000000001';
select is((select publication_status::text from public.products where slug = 'macarrao'), 'published', 'A complete product can be published without categories or menus');
select is((select count(*) from public.menu_products where product_id = '35000000-0000-0000-0000-000000000001'), 0::bigint, 'Publishing a product does not link it to a menu');

set local role authenticated;
set local request.jwt.claim.sub = '30000000-0000-0000-0000-000000000001';
select public.assign_product_category('35000000-0000-0000-0000-000000000001', '34000000-0000-0000-0000-000000000002');
select public.assign_product_category('35000000-0000-0000-0000-000000000001', '34000000-0000-0000-0000-000000000003');
reset role;

insert into public.product_prices (restaurant_id, product_id, menu_id, amount_minor)
values ('31000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000001', 3500);

insert into public.product_prices (restaurant_id, product_id, menu_id, unit_id, amount_minor)
values ('31000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000001', '32000000-0000-0000-0000-000000000001', 3800);
select is((select count(*) from public.menu_category_products where product_id = '35000000-0000-0000-0000-000000000001'), 2::bigint, 'A product can appear in multiple categories');
select is((select count(*) from public.product_prices where product_id = '35000000-0000-0000-0000-000000000001'), 4::bigint, 'Base, variation, menu and unit-menu prices are separate');

update public.unit_menus set enabled = false where unit_id = '32000000-0000-0000-0000-000000000001';
select is((select amount_minor from public.product_prices where unit_id = '32000000-0000-0000-0000-000000000001'), 3800::bigint, 'Disabled unit menu preserves price overrides');
update public.unit_menus set enabled = true where unit_id = '32000000-0000-0000-0000-000000000001';
select is((select amount_minor from public.product_prices where unit_id = '32000000-0000-0000-0000-000000000001'), 3800::bigint, 'Reassociated unit menu restores prior override');
select throws_ok(
    $$insert into public.product_media (restaurant_id, product_id, media_type, storage_path, content_type, byte_size) values ('31000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', 'photo', '31000000-0000-0000-0000-000000000001/test/gif.gif', 'image/gif', 1000)$$,
    '23514', null, 'Unsupported image format is rejected'
);

update public.platform_media_limits set max_photos_per_product = 0 where singleton;
update public.product_media set alt_text = 'Capa existente' where product_id = '35000000-0000-0000-0000-000000000001';
select is((select count(*) from public.product_media where product_id = '35000000-0000-0000-0000-000000000001'), 1::bigint, 'A reduced limit preserves existing media and permits cover changes');
select throws_ok(
    $$insert into public.product_media (restaurant_id, product_id, media_type, storage_path, content_type, byte_size) values ('31000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', 'photo', '31000000-0000-0000-0000-000000000001/test/new.jpg', 'image/jpeg', 500)$$,
    '23514', null, 'A new upload is subject to the reduced limit'
);

update public.products set slug = 'massa-artesanal' where id = '35000000-0000-0000-0000-000000000001';
select is((select count(*) from public.product_slug_history where product_id = '35000000-0000-0000-0000-000000000001'), 2::bigint, 'Product slug history preserves prior public links');

insert into public.menus (id, restaurant_id, slug, name)
values ('33000000-0000-0000-0000-000000000002', '31000000-0000-0000-0000-000000000001', 'jantar', 'Jantar');
insert into public.menu_products (restaurant_id, menu_id, product_id)
values ('31000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000002', '35000000-0000-0000-0000-000000000001');
insert into public.menu_category_products (restaurant_id, menu_id, category_id, product_id)
select restaurant_id, menu_id, id, '35000000-0000-0000-0000-000000000001' from public.menu_categories where menu_id = '33000000-0000-0000-0000-000000000002' and is_highlight;
insert into public.product_prices (restaurant_id, product_id, menu_id, amount_minor)
values ('31000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000002', 3700);
insert into public.unit_menu_product_availability (restaurant_id, unit_id, menu_id, product_id, availability)
values ('31000000-0000-0000-0000-000000000001', '32000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', 'unavailable_visible');

set local role authenticated;
delete from public.menu_category_products where category_id = '34000000-0000-0000-0000-000000000002';
reset role;
select is((select count(*) from public.menu_products where menu_id = '33000000-0000-0000-0000-000000000001'), 1::bigint, 'Removing one category preserves the menu product');
set local role authenticated;
select public.replace_menu_highlights('33000000-0000-0000-0000-000000000001', array['35000000-0000-0000-0000-000000000001'::uuid]);
delete from public.menu_category_products where category_id = '34000000-0000-0000-0000-000000000003';
reset role;
select is((select count(*) from public.menu_products where menu_id = '33000000-0000-0000-0000-000000000001'), 1::bigint, 'A highlighted product remains in the menu without a regular category');
set local role authenticated;
select public.replace_menu_highlights('33000000-0000-0000-0000-000000000001', array['35000000-0000-0000-0000-000000000001'::uuid]);
reset role;
select is((select count(*) from public.product_prices where menu_id = '33000000-0000-0000-0000-000000000001'), 2::bigint, 'Saving retained highlights preserves contextual prices');
set local role authenticated;
select public.replace_menu_highlights('33000000-0000-0000-0000-000000000001', array[]::uuid[]);
reset role;
select is((select count(*) from public.menu_products where menu_id = '33000000-0000-0000-0000-000000000001'), 0::bigint, 'Removing the last category removes the menu product');
select is((select count(*) from public.product_prices where menu_id = '33000000-0000-0000-0000-000000000001'), 0::bigint, 'Removing the menu product clears contextual prices');
select is((select count(*) from public.unit_menu_product_availability where menu_id = '33000000-0000-0000-0000-000000000001'), 0::bigint, 'Removing the menu product clears contextual availability');
select is((select count(*) from public.menu_products where menu_id = '33000000-0000-0000-0000-000000000002'), 1::bigint, 'Membership in other menus is unaffected');
select is((select amount_minor from public.product_prices where menu_id = '33000000-0000-0000-0000-000000000002'), 3700::bigint, 'Contextual prices in other menus are unaffected');
select is((select publication_status::text from public.products where id = '35000000-0000-0000-0000-000000000001'), 'published', 'Product remains published in the catalog');

update public.products set has_prices = false where id = '35000000-0000-0000-0000-000000000001';
select is((select count(*) from public.product_prices where product_id = '35000000-0000-0000-0000-000000000001'), 0::bigint, 'Omitting prices clears base, variant and contextual values');
select is((select publication_status::text from public.products where id = '35000000-0000-0000-0000-000000000001'), 'published', 'Complete products remain published without prices');
select is((select count(*) from public.product_variants where product_id = '35000000-0000-0000-0000-000000000001'), 1::bigint, 'Unpriced products retain their variations');

select throws_ok(
    $$insert into public.product_prices (restaurant_id, product_id, menu_id, unit_id, amount_minor) values ('31000000-0000-0000-0000-000000000001', '35000000-0000-0000-0000-000000000001', '33000000-0000-0000-0000-000000000001', '32000000-0000-0000-0000-000000000001', 3500)$$,
    '23514', null, 'A unit cannot assign a price to an unpriced product'
);

select throws_ok(
    $$update public.products set has_prices = true where id = '35000000-0000-0000-0000-000000000001'$$,
    '23514', null, 'Published products cannot enable prices without complete base values'
);

select * from finish();
rollback;
