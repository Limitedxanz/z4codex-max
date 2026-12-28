# Z4 CODEX Index Cache Optimization

## Changes
- Added browser-side persistent cache for public published Item catalog data.
- Item cache TTL: 5 minutes.
- Added a 5-minute expiry to the existing in-memory Item cache, so a long-open Index refreshes data after expiry.
- Added browser-side cache for public Set Bonus data (sets, requirements, and referenced item names).
- Set Bonus cache TTL: 60 seconds.
- Limited Event start/end eligibility is evaluated using the current time whenever cached Set Bonus data is applied.
- While Index remains open, a timer re-evaluates Limited Event visibility at the next start/end boundary.
- Cache storage failures (private browsing/quota) fall back to normal Supabase requests.

## Deliberately not cached
- Supabase Auth sessions, login state, user data, VIP status, Admin/Owner permissions, and all write operations.
- Equipment Builder selections and user-specific state are left on their existing persistence path.

## Vercel configuration
`vercel.json` was intentionally not given long-lived browser cache headers for unversioned `assets/js/index.js` and `assets/css/index.css`. Long browser TTLs on these filenames could leave clients running stale code after a deployment. Vercel already serves static files through its CDN; the main repeated read workload addressed here is the public Supabase catalog data.

## Freshness
- Published Item changes may take up to 5 minutes to appear on an already-open/reused browser cache.
- Set Bonus edits/status changes may take up to 60 seconds to appear after the cache has been populated.
- Limited Event start/end transitions are re-evaluated automatically at their exact stored timestamp (plus a small scheduling tolerance), without waiting for the cache TTL.

## Validation performed
- `node --check` passed for the updated `assets/js/index.js`.
- No live Supabase write/read test or Vercel production deployment test was performed in this environment.
