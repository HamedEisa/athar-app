-- ATHAR schema. Run in Supabase SQL editor (free tier). Mirrors backend/app/models.py.
create table if not exists villages(id text primary key default gen_random_uuid()::text, name_ar text not null, name_en text not null, governorate text default '', country char(2) default 'EG', active boolean default true);
create table if not exists categories(id text primary key default gen_random_uuid()::text, slug text unique not null, name_ar text not null, name_en text not null, active boolean default true);
create table if not exists profiles(
  id text primary key, anon_code text unique not null, full_name text not null, email text not null, phone text not null,
  village_id text references villages(id), area text default '', avatar_path text, role text not null default 'user' check (role in ('user','admin')),
  suspended boolean default false, deleted_at timestamptz, fcm_token text, created_at timestamptz default now());
create table if not exists items(
  id text primary key default gen_random_uuid()::text, owner_id text not null references profiles(id), title text not null check (char_length(title) between 3 and 120),
  category_id text not null references categories(id), description text default '', condition text not null check (condition in ('new','like_new','good','needs_repair')),
  village_id text references villages(id), area text default '', pickup_pref text default 'pickup' check (pickup_pref in ('pickup','delivery','either')),
  availability_note text default '', photos jsonb default '[]', status text not null default 'available' check (status in ('available','reserved','completed','removed')),
  created_at timestamptz default now(), updated_at timestamptz default now());
  -- no price column: ATHAR never sells
create index if not exists items_status_idx on items(status, created_at desc);
create table if not exists item_requests(
  id text primary key default gen_random_uuid()::text, item_id text not null references items(id), requester_id text not null references profiles(id),
  message text default '', status text not null default 'pending' check (status in ('pending','accepted','rejected','cancelled','completed')),
  cancel_reason text, cancelled_by text, owner_start boolean default false, requester_start boolean default false,
  owner_done boolean default false, requester_done boolean default false, created_at timestamptz default now(),
  unique(item_id, requester_id));
-- at most one accepted/completed request per item
create unique index if not exists one_active_reservation on item_requests(item_id) where status in ('accepted','completed');
create table if not exists messages(id text primary key default gen_random_uuid()::text, request_id text not null references item_requests(id), sender_id text not null references profiles(id), body text not null check (char_length(body) <= 1000), created_at timestamptz default now());
create index if not exists messages_req_idx on messages(request_id, created_at);
create table if not exists notifications(id text primary key default gen_random_uuid()::text, user_id text not null references profiles(id), kind text not null, ref_id text, text text not null, read boolean default false, created_at timestamptz default now());
create table if not exists reports(id text primary key default gen_random_uuid()::text, reporter_id text not null references profiles(id), target_type text not null, target_id text not null, reason text not null, status text default 'open', created_at timestamptz default now());
create table if not exists audit_logs(id text primary key default gen_random_uuid()::text, actor_id text, action text not null, target text, detail jsonb default '{}', created_at timestamptz default now());

insert into categories(slug,name_en,name_ar) values ('clothes','Clothes','ملابس'),('furniture','Furniture','أثاث'),('books','Books','كتب'),('toys','Toys','ألعاب'),('kitchen','Kitchen','أدوات مطبخ'),('electronics','Electronics','إلكترونيات'),('school','School supplies','مستلزمات مدرسية'),('other','Other','أخرى') on conflict do nothing;
insert into villages(name_ar,name_en,governorate) select 'كنيسة دمشيت','Kaniset Damshiet','Gharbia' where not exists (select 1 from villages);
