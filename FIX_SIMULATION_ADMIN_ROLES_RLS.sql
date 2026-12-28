-- Z4 CODEX: Fix Simulation RLS permission denied on public.admin_roles
-- Run this in Supabase SQL Editor AFTER the original boss database migration.
-- The SECURITY DEFINER helper checks roles without requiring browser clients
-- to have direct admin_roles access from nested RLS policy evaluation.

create or replace function public.z4_is_sim_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.admin_roles ar
    where ar.user_id = auth.uid()
      and lower(ar.role) in ('owner','admin')
  );
$$;

revoke all on function public.z4_is_sim_admin() from public;
grant execute on function public.z4_is_sim_admin() to anon, authenticated;

-- Boss catalog: visitors can read active bosses; only Admin/Owner can read inactive and write.
drop policy if exists "Public read active simulation bosses" on public.simulation_bosses;
create policy "Public read active simulation bosses"
on public.simulation_bosses for select to anon, authenticated
using (is_active = true or public.z4_is_sim_admin());

drop policy if exists "Owner Admin insert simulation bosses" on public.simulation_bosses;
create policy "Owner Admin insert simulation bosses"
on public.simulation_bosses for insert to authenticated
with check (public.z4_is_sim_admin());

drop policy if exists "Owner Admin update simulation bosses" on public.simulation_bosses;
create policy "Owner Admin update simulation bosses"
on public.simulation_bosses for update to authenticated
using (public.z4_is_sim_admin())
with check (public.z4_is_sim_admin());

drop policy if exists "Owner Admin delete simulation bosses" on public.simulation_bosses;
create policy "Owner Admin delete simulation bosses"
on public.simulation_bosses for delete to authenticated
using (public.z4_is_sim_admin());

-- Shared Skill Damage setting.
drop policy if exists "Owner Admin update simulation settings" on public.simulation_settings;
create policy "Owner Admin update simulation settings"
on public.simulation_settings for all to authenticated
using (public.z4_is_sim_admin())
with check (public.z4_is_sim_admin());

-- Boss image storage: keep public reads, protect all writes.
drop policy if exists "Owner Admin upload Z4 boss images" on storage.objects;
create policy "Owner Admin upload Z4 boss images"
on storage.objects for insert to authenticated
with check (bucket_id='z4-boss-images' and public.z4_is_sim_admin());

drop policy if exists "Owner Admin update Z4 boss images" on storage.objects;
create policy "Owner Admin update Z4 boss images"
on storage.objects for update to authenticated
using (bucket_id='z4-boss-images' and public.z4_is_sim_admin())
with check (bucket_id='z4-boss-images' and public.z4_is_sim_admin());

drop policy if exists "Owner Admin delete Z4 boss images" on storage.objects;
create policy "Owner Admin delete Z4 boss images"
on storage.objects for delete to authenticated
using (bucket_id='z4-boss-images' and public.z4_is_sim_admin());
