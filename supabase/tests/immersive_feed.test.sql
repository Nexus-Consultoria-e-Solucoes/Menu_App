begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;
select plan(28);

insert into auth.users (id, email) values
 ('51000000-0000-0000-0000-000000000001', 'feed-client-one@test.invalid'),
 ('51000000-0000-0000-0000-000000000002', 'feed-client-two@test.invalid'),
 ('51000000-0000-0000-0000-000000000003', 'feed-admin@test.invalid');
update public.profiles set role = 'admin' where id = '51000000-0000-0000-0000-000000000003';
insert into public.customer_profiles (user_id, display_name) values
 ('51000000-0000-0000-0000-000000000001', 'Cliente Um'), ('51000000-0000-0000-0000-000000000002', 'Cliente Dois');
insert into public.restaurants (id, name, slug, status) values ('52000000-0000-0000-0000-000000000001', 'Feed', 'feed-test', 'active');
insert into public.restaurant_units (id, restaurant_id, name, slug, status) values ('53000000-0000-0000-0000-000000000001', '52000000-0000-0000-0000-000000000001', 'Centro', 'centro', 'active');
insert into public.restaurant_admins (user_id, restaurant_id, manage_shared_content) values ('51000000-0000-0000-0000-000000000003', '52000000-0000-0000-0000-000000000001', false);
insert into public.menus (id, restaurant_id, name, slug) values ('54000000-0000-0000-0000-000000000001', '52000000-0000-0000-0000-000000000001', 'Almoço', 'almoco');
insert into public.unit_menus (restaurant_id, unit_id, menu_id) values ('52000000-0000-0000-0000-000000000001', '53000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001');

select is((select count(*) from public.menu_categories where menu_id = '54000000-0000-0000-0000-000000000001' and is_highlight), 1::bigint, 'Destaques criada automaticamente');
set constraints all immediate;
select throws_ok($$update public.menus set publication_status = 'published' where id = '54000000-0000-0000-0000-000000000001'$$, '23514', null, 'Cardápio sem destaque não publica');

insert into public.products (id, restaurant_id, name, slug, description) values ('55000000-0000-0000-0000-000000000001', '52000000-0000-0000-0000-000000000001', 'Prato', 'prato', 'Descrição');
insert into public.menu_products (restaurant_id, menu_id, product_id) values ('52000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001', '55000000-0000-0000-0000-000000000001');
insert into public.menu_category_products (restaurant_id, menu_id, category_id, product_id)
select restaurant_id, menu_id, id, '55000000-0000-0000-0000-000000000001' from public.menu_categories where menu_id = '54000000-0000-0000-0000-000000000001' and is_highlight;
insert into public.product_media (restaurant_id, product_id, media_type, storage_path, content_type, byte_size)
values ('52000000-0000-0000-0000-000000000001', '55000000-0000-0000-0000-000000000001', 'video', '52000000-0000-0000-0000-000000000001/test/first.mp4', 'video/mp4', 1000);
select throws_ok($$update public.products set publication_status = 'published' where id = '55000000-0000-0000-0000-000000000001'$$, '23514', null, 'Produto sem capa não publica');
update public.product_media set is_cover = true where product_id = '55000000-0000-0000-0000-000000000001';
update public.products set publication_status = 'published' where id = '55000000-0000-0000-0000-000000000001';
update public.menus set publication_status = 'published' where id = '54000000-0000-0000-0000-000000000001';
select is((select publication_status::text from public.menus where id = '54000000-0000-0000-0000-000000000001'), 'published', 'Cardápio com destaque publicado');
select throws_ok($$update public.products set publication_status = 'draft' where id = '55000000-0000-0000-0000-000000000001'$$, '23514', null, 'Último destaque protege publicação');
select throws_ok($$delete from public.menu_category_products where product_id = '55000000-0000-0000-0000-000000000001'$$, '23514', null, 'Último destaque não pode ser removido');
select throws_ok($$update public.product_media set is_cover = false where product_id = '55000000-0000-0000-0000-000000000001'$$, '23514', null, 'Capa obrigatória permanece');
insert into public.product_media (restaurant_id, product_id, media_type, storage_path, content_type, byte_size) values
 ('52000000-0000-0000-0000-000000000001', '55000000-0000-0000-0000-000000000001', 'video', '52000000-0000-0000-0000-000000000001/test/second.mp4', 'video/mp4', 1000),
 ('52000000-0000-0000-0000-000000000001', '55000000-0000-0000-0000-000000000001', 'video', '52000000-0000-0000-0000-000000000001/test/third.mp4', 'video/mp4', 1000);
select is((select count(*) from public.product_media where product_id = '55000000-0000-0000-0000-000000000001' and media_type = 'video'), 3::bigint, 'Três vídeos são aceitos');
select throws_ok($$insert into public.product_media (restaurant_id, product_id, media_type, storage_path, content_type, byte_size) values ('52000000-0000-0000-0000-000000000001', '55000000-0000-0000-0000-000000000001', 'video', '52000000-0000-0000-0000-000000000001/test/fourth.mp4', 'video/mp4', 1000)$$, '23514', null, 'O quarto vídeo é rejeitado');

set local role authenticated;
set local request.jwt.claim.sub = '51000000-0000-0000-0000-000000000001';
insert into public.product_likes (restaurant_id, product_id) values ('52000000-0000-0000-0000-000000000001', '55000000-0000-0000-0000-000000000001');
select throws_ok($$insert into public.product_likes (restaurant_id, product_id) values ('52000000-0000-0000-0000-000000000001', '55000000-0000-0000-0000-000000000001')$$, '23505', null, 'Uma curtida por conta e produto');
insert into public.product_comments (restaurant_id, product_id, body) values ('52000000-0000-0000-0000-000000000001', '55000000-0000-0000-0000-000000000001', 'Gostei!');
select is((select author_name from public.product_comments where product_id = '55000000-0000-0000-0000-000000000001'), 'Cliente Um', 'Nome público vem do perfil');
set local request.jwt.claim.sub = '51000000-0000-0000-0000-000000000002';
with removed as (delete from public.product_comments where product_id = '55000000-0000-0000-0000-000000000001' returning id) select is((select count(*) from removed), 0::bigint, 'Outro cliente não remove comentários');
set local request.jwt.claim.sub = '51000000-0000-0000-0000-000000000003';
with removed as (delete from public.product_comments where product_id = '55000000-0000-0000-0000-000000000001' returning id) select is((select count(*) from removed), 0::bigint, 'Admin sem escopo compartilhado não modera');
reset role;
update public.restaurant_admins set manage_shared_content = true where user_id = '51000000-0000-0000-0000-000000000003';
set local role authenticated;
with removed as (delete from public.product_comments where product_id = '55000000-0000-0000-0000-000000000001' returning id) select is((select count(*) from removed), 1::bigint, 'Admin com escopo compartilhado modera');
set local request.jwt.claim.sub = '51000000-0000-0000-0000-000000000001';
with removed as (delete from public.product_likes where product_id = '55000000-0000-0000-0000-000000000001' returning product_id) select is((select count(*) from removed), 1::bigint, 'Autor pode desfazer curtida');
reset role;
select is((select comments from public.product_engagement_totals('52000000-0000-0000-0000-000000000001', array['55000000-0000-0000-0000-000000000001'::uuid])), 0::bigint, 'Contagem de comentários reflete moderação');

select ok(public.record_analytics_page('56000000-0000-0000-0000-000000000001', '52000000-0000-0000-0000-000000000001', '53000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001', null, null, 'mobile', null), 'Abertura do cardápio registrada');
select ok(public.record_feed_event('56000000-0000-0000-0000-000000000002', '52000000-0000-0000-0000-000000000001', '53000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001', null, '55000000-0000-0000-0000-000000000001', 'mobile', null, null), 'Entrada em foco registrada');
select ok(public.record_feed_event('56000000-0000-0000-0000-000000000002', '52000000-0000-0000-0000-000000000001', '53000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001', null, '55000000-0000-0000-0000-000000000001', 'mobile', null, 5000), 'Duração atualizada no mesmo evento');
select is((select total from public.analytics_report(current_date, current_date, '52000000-0000-0000-0000-000000000001') where dimension = 'access'), 1::bigint, 'Visualização interna não incrementa acessos');
select is((select total from public.analytics_report(current_date, current_date, '52000000-0000-0000-0000-000000000001') where dimension = 'product_duration'), 5000::bigint, 'Tempo médio por produto agregado');
select ok(public.record_feed_event('56000000-0000-0000-0000-000000000003', '52000000-0000-0000-0000-000000000001', '53000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001', null, '55000000-0000-0000-0000-000000000001', 'mobile', null, 15000), 'Segunda visualização mensurada');
select ok(public.record_feed_event('56000000-0000-0000-0000-000000000002', '52000000-0000-0000-0000-000000000001', '53000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001', null, '55000000-0000-0000-0000-000000000001', 'mobile', null, 3000), 'Atualização atrasada é tolerada');
select is((select total from public.analytics_report(current_date, current_date, '52000000-0000-0000-0000-000000000001') where dimension = 'product_duration'), 10000::bigint, 'Média de cinco e quinze segundos é dez segundos, sem duplicação');
select ok(public.record_product_page_focus('56000000-0000-0000-0000-000000000004', '52000000-0000-0000-0000-000000000001', '53000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001', null, '55000000-0000-0000-0000-000000000001', 'mobile', null, null), 'Página direta do produto registra acesso');
select ok(public.record_product_page_focus('56000000-0000-0000-0000-000000000004', '52000000-0000-0000-0000-000000000001', '53000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001', null, '55000000-0000-0000-0000-000000000001', 'mobile', null, 10000), 'Tempo na página direta também é medido');
select is((select total from public.analytics_report(current_date, current_date, '52000000-0000-0000-0000-000000000001') where dimension = 'access'), 2::bigint, 'Página direta e seu tempo contam como um acesso');
select is((select total from public.analytics_report(current_date, current_date, '52000000-0000-0000-0000-000000000001') where dimension = 'product_view'), 3::bigint, 'Página direta conta uma visualização de produto');
select * from finish();
rollback;
