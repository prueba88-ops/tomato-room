-- Tomato Room: run this whole file in Supabase → SQL Editor.
create table profiles(id uuid primary key references auth.users on delete cascade, name text not null, color text not null);
create table rooms(
  id uuid primary key default gen_random_uuid(), name text not null, year int not null,
  owner uuid not null references auth.users,
  invite_code text unique not null default substr(md5(random()::text||clock_timestamp()::text),1,12),
  created_at timestamptz default now());
create table room_members(room_id uuid references rooms on delete cascade, user_id uuid references auth.users on delete cascade, primary key(room_id,user_id));
create table items(
  id uuid primary key default gen_random_uuid(), room_id uuid not null references rooms on delete cascade,
  type text not null check (type in ('note','image')),
  x float not null default 100, y float not null default 100, w float not null default 200, h float not null default 200,
  rot float not null default 0, z int not null default 0, text text default '', color text default '#fff3a3',
  image_path text, author uuid references auth.users, created_at timestamptz default now());
create table throws(
  id uuid primary key default gen_random_uuid(), room_id uuid not null references rooms on delete cascade,
  item_id uuid references items on delete cascade, x float not null, y float not null,
  rot float default 0, size float default 1, user_id uuid references auth.users, created_at timestamptz default now());

create function is_member(r uuid) returns boolean language sql security definer stable set search_path=public as
$$ select exists(select 1 from room_members where room_id=r and user_id=auth.uid()) $$;

create function create_room(n text, y int) returns rooms language plpgsql security definer set search_path=public as $$
declare r rooms; begin
  insert into rooms(name,year,owner) values(n,y,auth.uid()) returning * into r;
  insert into room_members values(r.id,auth.uid()); return r; end $$;

create function join_room(code text) returns uuid language plpgsql security definer set search_path=public as $$
declare rid uuid; begin
  select id into rid from rooms where invite_code=code;
  if rid is null then raise exception 'invalid invite'; end if;
  insert into room_members values(rid,auth.uid()) on conflict do nothing; return rid; end $$;

alter table profiles enable row level security; alter table rooms enable row level security;
alter table room_members enable row level security; alter table items enable row level security; alter table throws enable row level security;

create policy "profiles read" on profiles for select to authenticated using (id=auth.uid() or exists(
  select 1 from room_members a join room_members b on a.room_id=b.room_id where a.user_id=auth.uid() and b.user_id=profiles.id));
create policy "profiles insert" on profiles for insert to authenticated with check (id=auth.uid());
create policy "profiles update" on profiles for update to authenticated using (id=auth.uid());
create policy "rooms read" on rooms for select to authenticated using (is_member(id));
create policy "rooms rename" on rooms for update to authenticated using (is_member(id));
create policy "members read" on room_members for select to authenticated using (is_member(room_id));
create policy "items read" on items for select to authenticated using (is_member(room_id));
create policy "items insert" on items for insert to authenticated with check (is_member(room_id) and author=auth.uid());
create policy "items update" on items for update to authenticated using (is_member(room_id));
create policy "items delete" on items for delete to authenticated using (is_member(room_id));
create policy "throws read" on throws for select to authenticated using (is_member(room_id));
create policy "throws insert" on throws for insert to authenticated with check (is_member(room_id) and user_id=auth.uid());

-- Realtime
alter table items replica identity full;
alter publication supabase_realtime add table items, throws, rooms;

-- Image storage (public-read bucket, unguessable paths; only room members can upload)
insert into storage.buckets(id,name,public) values('scrapbook','scrapbook',true) on conflict do nothing;
create policy "scrapbook upload" on storage.objects for insert to authenticated
  with check (bucket_id='scrapbook' and is_member((storage.foldername(name))[1]::uuid));
create policy "scrapbook delete" on storage.objects for delete to authenticated
  using (bucket_id='scrapbook' and is_member((storage.foldername(name))[1]::uuid));
