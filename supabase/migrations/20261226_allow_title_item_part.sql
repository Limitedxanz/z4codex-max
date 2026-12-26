-- Z4 CODEX: permit all supported item_part values, including published Title items.
-- Run in Supabase SQL Editor before deploying this version.
alter table public.items
  drop constraint if exists items_item_part_values_check;

alter table public.items
  add constraint items_item_part_values_check
  check (
    item_part is null
    or item_part in (
      'nm_hair','nm_face','nm_top','nm_gloves','nm_pants','nm_shoes','nm_accs','nm_back','nm_ring','nm_orb',
      'de_hair','de_face','de_top','de_gloves','de_pants','de_shoes','de_accs','de_back','de_ring','de_orb',
      'orb','title','nickname','set',
      'hair','face','top','gloves','pants','shoes','accs','back','ring'
    )
  );
