-- Z4 CODEX Content Moderation Migration
-- Run once in Supabase SQL Editor. Admin word list is editable without code changes.
BEGIN;

CREATE TABLE IF NOT EXISTS public.moderation_words (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  term text NOT NULL,
  language text NOT NULL DEFAULT 'th',
  severity text NOT NULL DEFAULT 'block' CHECK (severity IN ('block','review')),
  is_active boolean NOT NULL DEFAULT true,
  match_variants boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT moderation_words_term_unique UNIQUE (term)
);

CREATE TABLE IF NOT EXISTS public.moderation_settings (
  id boolean PRIMARY KEY DEFAULT true CHECK (id = true),
  text_filter_enabled boolean NOT NULL DEFAULT true,
  image_filter_enabled boolean NOT NULL DEFAULT true,
  strictness text NOT NULL DEFAULT 'medium' CHECK (strictness IN ('low','medium','high')),
  manual_review_enabled boolean NOT NULL DEFAULT true,
  updated_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO public.moderation_settings (id) VALUES (true) ON CONFLICT (id) DO NOTHING;

ALTER TABLE public.feedback_submissions
  ADD COLUMN IF NOT EXISTS moderation_status text NOT NULL DEFAULT 'not_checked'
    CHECK (moderation_status IN ('not_checked','passed','review','blocked')),
  ADD COLUMN IF NOT EXISTS moderation_reason text,
  ADD COLUMN IF NOT EXISTS moderation_checked_at timestamptz;

ALTER TABLE public.moderation_words ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.moderation_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Z4 admins manage moderation words" ON public.moderation_words;
CREATE POLICY "Z4 admins manage moderation words" ON public.moderation_words
  FOR ALL TO authenticated
  USING (public.is_z4_admin()) WITH CHECK (public.is_z4_admin());
DROP POLICY IF EXISTS "Z4 admins manage moderation settings" ON public.moderation_settings;
CREATE POLICY "Z4 admins manage moderation settings" ON public.moderation_settings
  FOR ALL TO authenticated
  USING (public.is_z4_admin()) WITH CHECK (public.is_z4_admin());

-- Defense-in-depth: reject text containing an active block-term even if a client bypasses the UI.
CREATE OR REPLACE FUNCTION public.z4_block_prohibited_feedback_text()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $function$
DECLARE
  v_text text;
  v_term text;
BEGIN
  SELECT COALESCE(string_agg(x, ' '), '') INTO v_text
  FROM (VALUES (COALESCE(NEW.message,'')), (COALESCE(NEW.item_name,'')),
               (COALESCE(NEW.name,'')), (COALESCE(NEW.feedback_type,''))) AS t(x);
  v_text := pg_catalog.lower(pg_catalog.regexp_replace(v_text, '[[:space:][:punct:]]+', '', 'g'));
  IF EXISTS (
    SELECT 1 FROM public.moderation_words w
    WHERE w.is_active AND w.severity = 'block'
      AND pg_catalog.strpos(
        v_text,
        pg_catalog.lower(pg_catalog.regexp_replace(w.term, '[[:space:][:punct:]]+', '', 'g'))
      ) > 0
  ) THEN
    RAISE EXCEPTION 'ข้อความมีคำที่ไม่อนุญาต กรุณาแก้ไขก่อนส่ง';
  END IF;
  RETURN NEW;
END;
$function$;
DROP TRIGGER IF EXISTS z4_moderation_text_guard ON public.feedback_submissions;
CREATE TRIGGER z4_moderation_text_guard
BEFORE INSERT OR UPDATE OF message, item_name, name, feedback_type
ON public.feedback_submissions
FOR EACH ROW EXECUTE FUNCTION public.z4_block_prohibited_feedback_text();

COMMIT;

-- Verify
SELECT column_name, data_type FROM information_schema.columns
WHERE table_schema='public' AND table_name='feedback_submissions'
  AND column_name IN ('moderation_status','moderation_reason','moderation_checked_at');
SELECT tablename, policyname, cmd FROM pg_policies
WHERE schemaname='public' AND tablename IN ('moderation_words','moderation_settings');
