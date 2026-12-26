-- Z4 CODEX Announcement Bar
-- Run once in Supabase SQL Editor.
create table if not exists public.site_announcement (
  id integer primary key default 1 check (id = 1),
  message text not null default '',
  is_enabled boolean not null default false,
  speed_seconds integer not null default 28 check (speed_seconds between 12 and 60),
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);

alter table public.site_announcement enable row level security;
grant select on public.site_announcement to anon, authenticated;
grant insert, update on public.site_announcement to authenticated;

drop policy if exists "Public can read site announcement" on public.site_announcement;
create policy "Public can read site announcement"
on public.site_announcement for select to anon, authenticated
using (true);

drop policy if exists "Owner and Admin manage site announcement" on public.site_announcement;
create policy "Owner and Admin manage site announcement"
on public.site_announcement for all to authenticated
using (
  exists (
    select 1 from public.admin_roles ar
    where ar.user_id = auth.uid() and ar.role in ('owner','admin')
  )
)
with check (
  exists (
    select 1 from public.admin_roles ar
    where ar.user_id = auth.uid() and ar.role in ('owner','admin')
  )
);

insert into public.site_announcement (id,message,is_enabled,speed_seconds)
values (1,'ยินดีต้อนรับสู่ Z4 CODEX — ติดตามข่าวสารและสถานะการอัปเดตได้ที่นี่',true,28)
on conflict (id) do nothing;
