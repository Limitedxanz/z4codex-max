-- Z4 CODEX: Admin Dashboard + Item Approval
-- Run in Supabase Dashboard > SQL Editor.
-- Safe additive migration: keeps feedback_submissions and existing Storage objects.

create extension if not exists pgcrypto;

-- 1) Admin roles. Add an Auth user's UUID here after creating the admin account.
create table if not exists public.admin_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'admin' check (role in ('owner', 'admin', 'editor', 'reviewer')),
  created_at timestamptz not null default now()
);

alter table public.admin_roles enable row level security;
drop policy if exists "Admins can read own role" on public.admin_roles;
create policy "Admins can read own role"
on public.admin_roles for select to authenticated
using (user_id = auth.uid());
grant usage on schema public to authenticated;
grant select on public.admin_roles to authenticated;

-- SECURITY DEFINER helper avoids exposing admin_roles to anonymous visitors
-- when public catalog policies check whether the current user is an admin.
create or replace function public.is_z4_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admin_roles ar
    where ar.user_id = auth.uid()
      and ar.role in ('owner', 'admin', 'editor', 'reviewer')
  );
$$;
revoke all on function public.is_z4_admin() from public;
grant execute on function public.is_z4_admin() to anon, authenticated;

-- 2) Add moderation fields to the existing intake table.
alter table public.feedback_submissions
  add column if not exists status text not null default 'pending',
  add column if not exists admin_note text,
  add column if not exists reviewed_by uuid references auth.users(id),
  add column if not exists reviewed_at timestamptz;

-- Normalize old rows into the moderation queue.
update public.feedback_submissions set status = 'pending' where status is null or btrim(status) = '';

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'feedback_submissions_status_check'
      and conrelid = 'public.feedback_submissions'::regclass
  ) then
    alter table public.feedback_submissions
      add constraint feedback_submissions_status_check
      check (status in ('pending', 'in_review', 'revision', 'approved', 'rejected', 'reviewed'));
  end if;
end $$;

-- Only authenticated admins can read submissions. Anonymous INSERT policy stays in place.
grant select on public.feedback_submissions to authenticated;
drop policy if exists "Admins can read submissions" on public.feedback_submissions;
create policy "Admins can read submissions"
on public.feedback_submissions for select to authenticated
using (
  exists (
    select 1 from public.admin_roles ar
    where ar.user_id = auth.uid()
      and ar.role in ('owner', 'admin', 'editor', 'reviewer')
  )
);

-- 3) Canonical database for approved items. Existing Google Sheets data is not deleted.
create table if not exists public.items (
  id uuid primary key default gen_random_uuid(),
  item_code text unique,
  name text not null,
  description text,
  category text,
  rarity text,
  status text not null default 'published' check (status in ('draft', 'published', 'archived')),
  source_submission_id uuid unique references public.feedback_submissions(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.item_stats (
  item_id uuid primary key references public.items(id) on delete cascade,
  hit_atk numeric(12,3) not null default 0,
  grip_atk numeric(12,3) not null default 0,
  team_atk numeric(12,3) not null default 0,
  double_atk numeric(12,3) not null default 0,
  special_atk numeric(12,3) not null default 0,
  hit_def numeric(12,3) not null default 0,
  grip_def numeric(12,3) not null default 0,
  team_def numeric(12,3) not null default 0,
  double_def numeric(12,3) not null default 0,
  special_def numeric(12,3) not null default 0,
  hp numeric(12,3) not null default 0,
  sp numeric(12,3) not null default 0,
  cri numeric(12,3) not null default 0,
  cri_dmg numeric(12,3) not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.item_images (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.items(id) on delete cascade,
  storage_path text not null,
  sort_order integer not null default 0,
  is_primary boolean not null default false,
  created_at timestamptz not null default now(),
  unique (item_id, storage_path)
);

create index if not exists items_status_created_idx on public.items(status, created_at desc);
create index if not exists items_name_lower_idx on public.items(lower(name));
create index if not exists item_images_item_sort_idx on public.item_images(item_id, sort_order);

alter table public.items enable row level security;
alter table public.item_stats enable row level security;
alter table public.item_images enable row level security;

grant select on public.items, public.item_stats, public.item_images to anon, authenticated;

drop policy if exists "Published items are readable" on public.items;
create policy "Published items are readable"
on public.items for select to anon, authenticated
using (status = 'published' or public.is_z4_admin());

drop policy if exists "Published item stats are readable" on public.item_stats;
create policy "Published item stats are readable"
on public.item_stats for select to anon, authenticated
using (
  exists (
    select 1 from public.items i
    where i.id = item_stats.item_id
      and (i.status = 'published' or public.is_z4_admin())
  )
);

drop policy if exists "Published item images are readable" on public.item_images;
create policy "Published item images are readable"
on public.item_images for select to anon, authenticated
using (
  exists (
    select 1 from public.items i
    where i.id = item_images.item_id
      and (i.status = 'published' or public.is_z4_admin())
  )
);

-- Allow authenticated admins to create signed URLs for private submission images.
-- Existing anonymous upload policies on the new-item-images bucket are not changed.
drop policy if exists "Admins can read submitted item images" on storage.objects;
create policy "Admins can read submitted item images"
on storage.objects for select to authenticated
using (
  bucket_id = 'new-item-images'
  and public.is_z4_admin()
);

-- 4) One atomic review operation: approval creates item + stats + image records.
create or replace function public.admin_review_submission(
  p_submission_id uuid,
  p_status text,
  p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_submission public.feedback_submissions%rowtype;
  v_item_id uuid;
  v_path text;
  v_order bigint;
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  if not exists (
    select 1 from public.admin_roles ar
    where ar.user_id = auth.uid()
      and ar.role in ('owner', 'admin', 'editor', 'reviewer')
  ) then
    raise exception 'Admin permission required';
  end if;

  if p_status not in ('in_review', 'revision', 'approved', 'rejected', 'reviewed') then
    raise exception 'Invalid review status';
  end if;

  select * into v_submission
  from public.feedback_submissions
  where id = p_submission_id
  for update;

  if not found then
    raise exception 'Submission not found';
  end if;

  if v_submission.submission_type = 'add_item' then
    if p_status = 'reviewed' then
      raise exception 'Item submissions cannot use reviewed status';
    end if;

    if p_status = 'approved' then
      if v_submission.item_name is null or btrim(v_submission.item_name) = '' then
        raise exception 'Item name is required';
      end if;

      select id into v_item_id
      from public.items
      where source_submission_id = p_submission_id;

      if v_item_id is null then
        insert into public.items (name, description, status, source_submission_id)
        values (btrim(v_submission.item_name), nullif(btrim(v_submission.message), ''), 'published', p_submission_id)
        returning id into v_item_id;

        insert into public.item_stats (
          item_id, hit_atk, grip_atk, team_atk, double_atk, special_atk,
          hit_def, grip_def, team_def, double_def, special_def,
          hp, sp, cri, cri_dmg
        ) values (
          v_item_id,
          coalesce(v_submission.hit_atk, 0), coalesce(v_submission.grip_atk, 0),
          coalesce(v_submission.team_atk, 0), coalesce(v_submission.double_atk, 0),
          coalesce(v_submission.special_atk, 0), coalesce(v_submission.hit_def, 0),
          coalesce(v_submission.grip_def, 0), coalesce(v_submission.team_def, 0),
          coalesce(v_submission.double_def, 0), coalesce(v_submission.special_def, 0),
          coalesce(v_submission.hp, 0), coalesce(v_submission.sp, 0),
          coalesce(v_submission.cri, 0), coalesce(v_submission.cri_dmg, 0)
        );

        if coalesce(array_length(v_submission.image_paths, 1), 0) > 0 then
          for v_path, v_order in
            select path, ordinality
            from unnest(v_submission.image_paths) with ordinality as paths(path, ordinality)
          loop
            insert into public.item_images (item_id, storage_path, sort_order, is_primary)
            values (v_item_id, v_path, v_order::integer, v_order = 1)
            on conflict (item_id, storage_path) do nothing;
          end loop;
        end if;
      end if;
    end if;
  else
    if p_status in ('approved', 'revision', 'in_review') then
      if p_status = 'approved' then
        raise exception 'Feedback cannot be approved as an item';
      end if;
    end if;
  end if;

  update public.feedback_submissions
  set status = p_status,
      admin_note = nullif(btrim(coalesce(p_note, '')), ''),
      reviewed_by = auth.uid(),
      reviewed_at = now()
  where id = p_submission_id;

  return jsonb_build_object('success', true, 'status', p_status, 'item_id', v_item_id);
end;
$$;

revoke all on function public.admin_review_submission(uuid, text, text) from public;
grant execute on function public.admin_review_submission(uuid, text, text) to authenticated;

-- Helpful note: create an Auth user first, then add their UUID to admin_roles.
-- Example (replace with the UUID shown in Authentication > Users):
-- insert into public.admin_roles (user_id, role)
-- values ('00000000-0000-0000-0000-000000000000', 'owner')
-- on conflict (user_id) do update set role = excluded.role;
