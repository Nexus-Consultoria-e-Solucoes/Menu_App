-- Required configuration for a newly initialized Menu App database.
insert into public.features (key, name, is_paid)
values ('menu', 'Cardápio', false);

insert into public.platform_media_limits (
    max_photos_per_product, max_photo_bytes, max_videos_per_product, max_video_bytes
) values (8, 5000000, 3, 50000000);

insert into storage.buckets (id, name, public, allowed_mime_types)
values
    ('restaurant-assets', 'restaurant-assets', false, array['image/jpeg', 'image/png', 'image/webp']),
    ('menu-media-originals', 'menu-media-originals', false, array['image/jpeg', 'image/png', 'image/webp', 'video/mp4', 'video/webm']);

-- Existing Auth identities, if any, need their application profile.
insert into public.profiles (id)
select id from auth.users
on conflict (id) do nothing;

select cron.schedule('menu-app-analytics-retention', '0 * * * *',
    $$delete from public.analytics_events where occurred_at < now() - interval '30 days'$$);
