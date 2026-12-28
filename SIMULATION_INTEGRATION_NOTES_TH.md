# Z4 CODEX – Simulation Integration

## Changes
- Added `simulation.html` using the supplied `Z4_Damage_Calculator_Simulation_v4.html` source.
- Main navigation is now Home / Simulation / Feedback / Login.
- Renamed the public Admin navigation label to Login; the existing `admin.html` route and authentication flow are preserved.
- Simulation calculation is available to all visitors.
- Simulation boss/skill manager is hidden by default and only revealed after Supabase Auth session + `admin_roles.role` check for `admin` or `owner`.
- The user-editable demo role selector was removed.

## Important limitation to resolve before production
The supplied v4 calculator stores boss settings in browser `localStorage` (per browser/device). This integration preserves that behavior. It does NOT provide shared, database-backed boss settings across users/devices. Also, hiding the manager and checking `admin_roles` in the browser is a UI access control, not a substitute for server-side authorization. For production-safe shared settings, create a Supabase boss-settings table and RLS policies that allow only `admin`/`owner` to INSERT/UPDATE/DELETE, then load settings from that table.

## Validation
- Inline JavaScript syntax in `simulation.html` checked with Node.js.
- Navigation presence checked on Home, Feedback, Login, Item Manage, Bonus Set, and Simulation pages.
- Supabase production login and database permissions were not exercised in this environment.
