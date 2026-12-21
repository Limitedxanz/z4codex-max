Z4 CODEX - Level Dropdown & Ability Visibility Update

Included:
- index.html
- feedback.html
- admin.html

Changes:
1. Feedback: Level dropdown is shown and required for Normal, DE, and Set categories.
   Options: Medium, High, Unique, Rare, Legend, Ultimate, Mystic.
2. Admin: Level dropdown is shown for Normal, DE, and Set; classification save sends p_level.
3. Admin Ability panel is shown only when Category is Title. It updates dynamically when Category changes.
4. Orb remains a shared category and does not require Level or Item Part.

Important:
- Replace the corresponding deployed HTML files with these versions.
- The Supabase level columns and RPC migration must already be applied.
- JavaScript syntax checked; live Supabase/Vercel behavior has not been tested from this package.
