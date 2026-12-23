-- Z4 Codex: prevent duplicate Add New Item names at database level.
-- Safe/non-destructive: creates or replaces only a trigger function and trigger.
-- Run in Supabase SQL Editor. Existing rows are not deleted or modified.

CREATE OR REPLACE FUNCTION public.z4_prevent_duplicate_item_submission()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog
AS $$
DECLARE
  v_name text;
BEGIN
  IF NEW.submission_type IS DISTINCT FROM 'add_item' THEN
    RETURN NEW;
  END IF;

  v_name := lower(btrim(coalesce(NEW.item_name, '')));
  IF v_name = '' THEN
    RAISE EXCEPTION 'Item name is required' USING ERRCODE = '23514';
  END IF;

  -- Serialize simultaneous submissions for the same normalized name.
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_name, 0));

  IF EXISTS (
    SELECT 1 FROM public.items i
    WHERE lower(btrim(i.name)) = v_name
  ) THEN
    RAISE EXCEPTION 'An item with this name already exists' USING ERRCODE = '23505';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.feedback_submissions f
    WHERE f.submission_type = 'add_item'
      AND lower(btrim(f.item_name)) = v_name
      AND f.id IS DISTINCT FROM NEW.id
  ) THEN
    RAISE EXCEPTION 'An item submission with this name already exists' USING ERRCODE = '23505';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS z4_prevent_duplicate_item_submission
ON public.feedback_submissions;

CREATE TRIGGER z4_prevent_duplicate_item_submission
BEFORE INSERT OR UPDATE OF item_name, submission_type
ON public.feedback_submissions
FOR EACH ROW
EXECUTE FUNCTION public.z4_prevent_duplicate_item_submission();

REVOKE ALL ON FUNCTION public.z4_prevent_duplicate_item_submission() FROM PUBLIC;
