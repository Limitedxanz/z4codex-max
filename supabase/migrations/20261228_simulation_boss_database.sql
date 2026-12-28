-- Z4 CODEX: Shared Simulation Boss Database
-- Run once in Supabase Dashboard > SQL Editor before deploying this build.
create extension if not exists pgcrypto;

create table if not exists public.simulation_bosses (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text not null default '',
  hp numeric(15,2) not null default 150000 check (hp > 0),
  def numeric(15,2) not null default 0 check (def >= 0),
  k numeric(15,2) not null default 10000 check (k > 0),
  icon text not null default '♛',
  image_path text,
  theme text not null default 'z4',
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists simulation_bosses_public_order_idx
  on public.simulation_bosses(is_active, sort_order, name);

create table if not exists public.simulation_settings (
  id integer primary key check (id = 1),
  skill_dmg_base numeric(12,3) not null default 15.327 check (skill_dmg_base >= 0),
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);
insert into public.simulation_settings(id,skill_dmg_base)
values (1,15.327) on conflict (id) do nothing;

-- Seed the existing demo bosses once; existing records are not overwritten.
insert into public.simulation_bosses(name,description,hp,def,k,icon,theme,sort_order)
select v.name,v.description,v.hp,v.def,v.k,v.icon,v.theme,v.sort_order
from (values
 ('Clown','',150000::numeric,0::numeric,10000::numeric,'♛','z4',1),
 ('Clown SSS','',500000::numeric,0::numeric,10000::numeric,'♜','red',2),
 ('Hotel Arcade','',60000::numeric,0::numeric,10000::numeric,'✦','pink',3),
 ('Harlem Arcade','',90000::numeric,0::numeric,10000::numeric,'✦','orange',4),
 ('H.Rose Arcade','',120000::numeric,0::numeric,10000::numeric,'✦','darkorange',5),
 ('Subway Arcade','',150000::numeric,0::numeric,10000::numeric,'✦','blue',6)
) as v(name,description,hp,def,k,icon,theme,sort_order)
where not exists (
  select 1 from public.simulation_bosses b where lower(b.name)=lower(v.name)
);

alter table public.simulation_bosses enable row level security;
alter table public.simulation_settings enable row level security;
grant select on public.simulation_bosses, public.simulation_settings to anon, authenticated;
grant insert, update, delete on public.simulation_bosses to authenticated;
grant insert, update on public.simulation_settings to authenticated;

drop policy if exists "Public read active simulation bosses" on public.simulation_bosses;
create policy "Public read active simulation bosses"
on public.simulation_bosses for select to anon, authenticated
using (is_active = true or exists (
  select 1 from public.admin_roles ar
  where ar.user_id = auth.uid() and ar.role in ('owner','admin')
));

drop policy if exists "Owner Admin insert simulation bosses" on public.simulation_bosses;
create policy "Owner Admin insert simulation bosses"
on public.simulation_bosses for insert to authenticated
with check (exists (
  select 1 from public.admin_roles ar
  where ar.user_id = auth.uid() and ar.role in ('owner','admin')
));

drop policy if exists "Owner Admin update simulation bosses" on public.simulation_bosses;
create policy "Owner Admin update simulation bosses"
on public.simulation_bosses for update to authenticated
using (exists (
  select 1 from public.admin_roles ar
  where ar.user_id = auth.uid() and ar.role in ('owner','admin')
))
with check (exists (
  select 1 from public.admin_roles ar
  where ar.user_id = auth.uid() and ar.role in ('owner','admin')
));

drop policy if exists "Owner Admin delete simulation bosses" on public.simulation_bosses;
create policy "Owner Admin delete simulation bosses"
on public.simulation_bosses for delete to authenticated
using (exists (
  select 1 from public.admin_roles ar
  where ar.user_id = auth.uid() and ar.role in ('owner','admin')
));

drop policy if exists "Public read simulation settings" on public.simulation_settings;
create policy "Public read simulation settings"
on public.simulation_settings for select to anon, authenticated using (id = 1);

drop policy if exists "Owner Admin update simulation settings" on public.simulation_settings;
create policy "Owner Admin update simulation settings"
on public.simulation_settings for all to authenticated
using (exists (
  select 1 from public.admin_roles ar
  where ar.user_id = auth.uid() and ar.role in ('owner','admin')
))
with check (exists (
  select 1 from public.admin_roles ar
  where ar.user_id = auth.uid() and ar.role in ('owner','admin')
));

-- Public bucket: everyone can view boss artwork; only Owner/Admin can manage files.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('z4-boss-images','z4-boss-images',true,5242880,array['image/png','image/jpeg','image/webp','image/gif'])
on conflict (id) do update set public=true,file_size_limit=5242880,
  allowed_mime_types=array['image/png','image/jpeg','image/webp','image/gif'];

drop policy if exists "Public can view Z4 boss images" on storage.objects;
create policy "Public can view Z4 boss images"
on storage.objects for select to anon, authenticated
using (bucket_id = 'z4-boss-images');

drop policy if exists "Owner Admin upload Z4 boss images" on storage.objects;
create policy "Owner Admin upload Z4 boss images"
on storage.objects for insert to authenticated
with check (
 bucket_id='z4-boss-images' and exists (
  select 1 from public.admin_roles ar
  where ar.user_id=auth.uid() and ar.role in ('owner','admin')
 )
);

drop policy if exists "Owner Admin update Z4 boss images" on storage.objects;
create policy "Owner Admin update Z4 boss images"
on storage.objects for update to authenticated
using (
 bucket_id='z4-boss-images' and exists (
  select 1 from public.admin_roles ar
  where ar.user_id=auth.uid() and ar.role in ('owner','admin')
 )
)
with check (
 bucket_id='z4-boss-images' and exists (
  select 1 from public.admin_roles ar
  where ar.user_id=auth.uid() and ar.role in ('owner','admin')
 )
);

drop policy if exists "Owner Admin delete Z4 boss images" on storage.objects;
create policy "Owner Admin delete Z4 boss images"
on storage.objects for delete to authenticated
using (
 bucket_id='z4-boss-images' and exists (
  select 1 from public.admin_roles ar
  where ar.user_id=auth.uid() and ar.role in ('owner','admin')
 )
);
