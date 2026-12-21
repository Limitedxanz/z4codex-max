Z4 CODEX — CONTENT MODERATION UPDATE

PACKAGE CONTENTS
- index.html
- feedback.html
- admin.html
- z4-content-moderation-migration.sql
- supabase/functions/z4-content-moderation/index.ts
- z4-admin-content-edit-migration.sql
- z4-level-ability-migration.sql

IMPORTANT: The Edge Function source in this package is the corrected version.
It returns the decision field expected by feedback.html: passed, review, or blocked.
It checks both text and images using omni-moderation-latest, and reads the editable
moderation_words and moderation_settings tables using the Supabase service role
available in the Edge Function runtime. Never put OPENAI_API_KEY or a service-role
key in any HTML file.

INSTALLATION
1. In Supabase SQL Editor, run z4-content-moderation-migration.sql once if you have
   not already run it. It creates moderation_words, moderation_settings, adds
   moderation result columns to feedback_submissions, and installs a database
   trigger for block-level custom words.
2. In Supabase Dashboard > Edge Functions > z4-content-moderation > Code, replace
   the complete index.ts with supabase/functions/z4-content-moderation/index.ts
   from this package, then Deploy the function again.
3. Confirm the OPENAI_API_KEY secret exists in Edge Function Secrets. Supabase
   provides SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY to Edge Functions at runtime;
   do not expose or paste the service-role key into browser code.
4. Keep Verify JWT OFF for this public Feedback flow, because anonymous visitors
   must be able to submit. The function must still be protected against abuse with
   suitable rate limiting / CAPTCHA and an origin allowlist before wide public use.
5. Deploy index.html, feedback.html, and admin.html to Vercel, preserving the
   existing project files and assets.
6. Sign in as a Z4 Admin > open “ตั้งค่า Content Moderation”. Add custom terms,
   choose block or review, and save moderation settings.

DECISIONS
- passed: submission may continue.
- review: submission may be stored with moderation_status=review for Admin review.
- blocked: submission is rejected before Storage upload.
- If moderation cannot run or configuration is unavailable, submission fails closed.

NOTES
- Text scanning uses the editable dictionary plus OpenAI Moderation.
- Image scanning runs before upload to Storage for Add Item submissions.
- The UI currently attaches images only in Add Item mode.
- AI moderation is not a legal determination and cannot guarantee detection of
  every harmful or illegal item. Do not use suspected child sexual abuse material
  as a test input.
- The SQL migration should not be run repeatedly unless reviewed; run it once.
