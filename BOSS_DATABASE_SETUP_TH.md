# Z4 CODEX – Boss Database Setup

## What changed
- Added shared `simulation_bosses` database table for boss name, description, HP, DEF, Defense K, icon, theme, image path, active state and ordering.
- Added `simulation_settings` for the shared Skill Damage base value.
- Simulation now loads active bosses from Supabase for all visitors.
- Owner/Admin can add, edit, delete bosses and upload/replace/remove boss images.
- Boss images are stored in the public Supabase Storage bucket `z4-boss-images`.
- RLS policies enforce Owner/Admin write access. UI hiding is not the security boundary.

## Required Supabase step
Before deploying, open Supabase Dashboard → SQL Editor and run:
`supabase/migrations/20261228_simulation_boss_database.sql`

The migration creates and seeds the database and storage bucket. It assumes the existing `public.admin_roles(user_id, role)` table from the Z4 CODEX admin migration.

## Deployment
Deploy the ZIP contents to the existing Vercel project, preserving the folder structure.

## Important
- This code cannot execute SQL against your Supabase project from this workspace. Run the migration first.
- After migration, sign in with an account whose `admin_roles.role` is `admin` or `owner`.
- Verify public boss selection, admin create/edit/delete, and image upload/remove in the deployed site.
- Existing browser-only Local Storage boss edits are not migrated automatically. The migration seeds the six built-in demo bosses; manually recreate any custom local-only bosses in the new manager if needed.
