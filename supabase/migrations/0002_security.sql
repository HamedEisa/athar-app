-- Row Level Security. The mobile app only talks to Supabase Auth and Storage directly.
-- All data goes through the FastAPI backend (connects with the database owner role, bypassing RLS).
-- With RLS on and no policies, the public anon/authenticated API roles get zero direct table access.
alter table villages enable row level security;
alter table categories enable row level security;
alter table profiles enable row level security;
alter table items enable row level security;
alter table item_requests enable row level security;
alter table messages enable row level security;
alter table notifications enable row level security;
alter table reports enable row level security;
alter table audit_logs enable row level security;

-- Storage: public-read bucket "item-photos", writes only inside the user's own folder, images only, 5 MB.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('item-photos','item-photos',true,5242880,array['image/jpeg','image/png','image/webp']) on conflict (id) do nothing;
create policy "photos insert own folder" on storage.objects for insert to authenticated
  with check (bucket_id='item-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "photos delete own folder" on storage.objects for delete to authenticated
  using (bucket_id='item-photos' and (storage.foldername(name))[1] = auth.uid()::text);

-- FIRST ADMIN: never via the app. Register normally, then run once in the SQL editor:
--   update profiles set role='admin' where email='YOUR_EMAIL';
