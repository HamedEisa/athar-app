-- Batch B: separate phone consent, chat read status and images, blocks, expired status, the 10 spec categories.
alter table item_requests add column if not exists owner_phone_ok boolean default false;
alter table item_requests add column if not exists requester_phone_ok boolean default false;
alter table messages add column if not exists read_at timestamptz;
alter table messages add column if not exists image_path text;
create table if not exists blocks(blocker_id text not null references profiles(id), blocked_id text not null references profiles(id), created_at timestamptz default now(), primary key(blocker_id, blocked_id));
alter table blocks enable row level security;
alter table items drop constraint if exists items_status_check;
alter table items add constraint items_status_check check (status in ('available','reserved','completed','removed','expired'));
insert into categories(slug,name_en,name_ar) values
 ('furniture','Furniture','أثاث'),('electronics','Electronics','إلكترونيات'),('clothes','Clothes and Shoes','ملابس وأحذية'),
 ('books','Books and Education','كتب وتعليم'),('toys','Toys and Games','ألعاب'),('household','Household Items','أدوات منزلية'),
 ('kitchen','Kitchen Equipment','أدوات مطبخ'),('sports','Sports Equipment','رياضة'),('food','Food and Groceries','طعام ومواد غذائية'),('other','Other Items','أخرى')
on conflict (slug) do update set name_en=excluded.name_en, name_ar=excluded.name_ar, active=true;
update categories set active=false where slug not in ('furniture','electronics','clothes','books','toys','household','kitchen','sports','food','other');
