Z4 CODEX - Display Label Format Update

Updated visible English ability labels consistently across:
- index.html
- feedback.html
- admin.html

Display format:
Hit Atk, Grip Atk, Team Atk, Double Atk, Special Atk, A.Atk (rendered as A.Atk/A.Atk? see note)
Hit Def, Grip Def, Team Def, Double Def, Special Def, A.Def
HP, SP, Cri, Cri Dmg

Database field names and Supabase column keys were not changed.
Only user-facing labels were updated.
Inline JavaScript syntax checked with node --check.
