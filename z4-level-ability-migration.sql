-- Z4 CODEX: Add item Level selection and make Ability visible only for Title.
-- Back up your database before running this migration.
-- This keeps existing roles and SECURITY DEFINER checks in the Admin RPCs.

BEGIN;

ALTER TABLE public.feedback_submissions
  ADD COLUMN IF NOT EXISTS level text;
ALTER TABLE public.items
  ADD COLUMN IF NOT EXISTS level text;

ALTER TABLE public.feedback_submissions
  DROP CONSTRAINT IF EXISTS feedback_submissions_level_check;
ALTER TABLE public.feedback_submissions
  ADD CONSTRAINT feedback_submissions_level_check
  CHECK (level IS NULL OR level IN ('Medium','High','Unique','Rare','Legend','Ultimate','Mystic'));

-- Replace the existing 3-argument classification RPC with a 4-argument version.
DROP FUNCTION IF EXISTS public.admin_update_submission_classification(uuid,text,text);

CREATE OR REPLACE FUNCTION public.admin_review_submission(p_submission_id uuid, p_status text, p_note text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  v_submission public.feedback_submissions%ROWTYPE;
  v_item_id uuid;
  v_path text;
  v_order bigint;
  v_can_publish boolean;
  v_expected_prefix text;
  v_part_suffix text;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.admin_roles ar
    WHERE ar.user_id = auth.uid()
      AND ar.role IN ('owner','admin','editor','reviewer')
  ) THEN
    RAISE EXCEPTION 'Admin permission required';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.admin_roles ar
    WHERE ar.user_id = auth.uid()
      AND ar.role IN ('owner','admin')
  ) INTO v_can_publish;

  IF p_status IS NULL OR p_status NOT IN (
    'in_review','revision','approved','rejected','reviewed'
  ) THEN
    RAISE EXCEPTION 'Invalid review status';
  END IF;

  SELECT *
  INTO v_submission
  FROM public.feedback_submissions
  WHERE id = p_submission_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Submission not found';
  END IF;

  IF v_submission.submission_type = 'add_item' THEN

    IF p_status = 'reviewed' THEN
      RAISE EXCEPTION 'Item submissions cannot use reviewed status';
    END IF;

    IF p_status = 'approved' AND NOT v_can_publish THEN
      RAISE EXCEPTION 'Only Owner/Admin can publish items';
    END IF;

    IF p_status = 'approved' THEN

      IF v_submission.item_name IS NULL
         OR pg_catalog.btrim(v_submission.item_name) = '' THEN
        RAISE EXCEPTION 'Item name is required';
      END IF;

      IF v_submission.category IS NULL
         OR v_submission.category NOT IN ('Normal','DE','Orb','Title','Set') THEN
        RAISE EXCEPTION 'Item category must be Normal, DE, Orb, Title or Set';
      END IF;

      -- Title and Set do not require Item Part.
      IF v_submission.category IN ('Normal','DE') THEN

        v_expected_prefix := CASE
          WHEN v_submission.category = 'Normal' THEN 'nm_'
          WHEN v_submission.category = 'DE' THEN 'de_'
        END;

        IF v_submission.item_part IS NULL
           OR pg_catalog.left(v_submission.item_part,3) <> v_expected_prefix THEN
          RAISE EXCEPTION 'Item part must match category prefix (%)',
            v_expected_prefix;
        END IF;

        v_part_suffix :=
          pg_catalog.substr(v_submission.item_part, 4);

        IF v_part_suffix NOT IN (
          'hair','face','top','gloves','pants',
          'shoes','accs','back','ring','orb'
        ) THEN
          RAISE EXCEPTION 'Invalid item part';
        END IF;

      END IF;

      SELECT id
      INTO v_item_id
      FROM public.items
      WHERE source_submission_id = p_submission_id;

      IF v_item_id IS NULL THEN

        INSERT INTO public.items(
          name,
          description,
          category,
          item_part,
          level,
          status,
          source_submission_id
        )
        VALUES (
          pg_catalog.btrim(v_submission.item_name),
          NULLIF(pg_catalog.btrim(v_submission.message),''),
          v_submission.category,
          CASE
            WHEN v_submission.category IN ('Title','Set') THEN NULL
            WHEN v_submission.category = 'Orb' THEN 'orb'
            ELSE v_submission.item_part
          END,
          v_submission.level,
          'published',
          p_submission_id
        )
        RETURNING id INTO v_item_id;

        INSERT INTO public.item_stats(
          item_id,
          hit_atk,grip_atk,team_atk,double_atk,special_atk,
          hit_def,grip_def,team_def,double_def,special_def,
          hp,sp,cri,cri_dmg
        )
        VALUES (
          v_item_id,
          COALESCE(v_submission.hit_atk,0),
          COALESCE(v_submission.grip_atk,0),
          COALESCE(v_submission.team_atk,0),
          COALESCE(v_submission.double_atk,0),
          COALESCE(v_submission.special_atk,0),
          COALESCE(v_submission.hit_def,0),
          COALESCE(v_submission.grip_def,0),
          COALESCE(v_submission.team_def,0),
          COALESCE(v_submission.double_def,0),
          COALESCE(v_submission.special_def,0),
          COALESCE(v_submission.hp,0),
          COALESCE(v_submission.sp,0),
          COALESCE(v_submission.cri,0),
          COALESCE(v_submission.cri_dmg,0)
        );

        IF COALESCE(
          pg_catalog.array_length(v_submission.image_paths,1),0
        ) > 0 THEN

          FOR v_path,v_order IN
            SELECT path,ordinality
            FROM pg_catalog.unnest(v_submission.image_paths)
            WITH ORDINALITY AS paths(path,ordinality)
          LOOP
            INSERT INTO public.item_images(
              item_id,storage_path,sort_order,is_primary
            )
            VALUES (
              v_item_id,
              v_path,
              v_order::integer,
              v_order = 1
            )
            ON CONFLICT(item_id,storage_path) DO NOTHING;
          END LOOP;

        END IF;
      END IF;
    END IF;

  ELSE
    IF p_status = 'approved' THEN
      RAISE EXCEPTION 'Feedback cannot be approved as an item';
    END IF;
  END IF;

  UPDATE public.feedback_submissions
  SET
    status = p_status,
    admin_note = NULLIF(
      pg_catalog.btrim(COALESCE(p_note,'')),''
    ),
    reviewed_by = auth.uid(),
    reviewed_at = pg_catalog.now()
  WHERE id = p_submission_id;

  RETURN pg_catalog.jsonb_build_object(
    'success',true,
    'status',p_status,
    'item_id',v_item_id
  );
END;
$function$

CREATE OR REPLACE FUNCTION public.admin_update_submission_classification(p_submission_id uuid, p_category text, p_item_part text, p_level text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  v_part text;
  v_suffix text;
  v_prefix text;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.admin_roles ar
    WHERE ar.user_id = auth.uid()
      AND ar.role IN ('owner','admin','editor','reviewer')
  ) THEN
    RAISE EXCEPTION 'Admin permission required';
  END IF;

  IF p_category IS NULL
     OR p_category NOT IN ('Normal','DE','Orb','Title','Set') THEN
    RAISE EXCEPTION 'Invalid item category';
  END IF;

  IF p_category IN ('Title','Set') THEN
    v_part := NULL;
  ELSIF p_category = 'Orb' THEN
    v_part := 'orb';
  ELSE
    v_prefix := CASE
      WHEN p_category = 'Normal' THEN 'nm_'
      WHEN p_category = 'DE' THEN 'de_'
    END;

    v_part := pg_catalog.lower(pg_catalog.btrim(COALESCE(p_item_part,'')));

    -- Accept either bare part or prefixed part.
    IF pg_catalog.left(v_part,3) IN ('nm_','de_') THEN
        v_suffix := pg_catalog.substr(v_part, 4);
    ELSE
      v_suffix := v_part;
    END IF;

    IF v_suffix NOT IN (
      'hair','face','top','gloves','pants',
      'shoes','accs','back','ring','orb'
    ) THEN
      RAISE EXCEPTION 'Valid item part must be selected';
    END IF;

    v_part := v_prefix || v_suffix;
  END IF;

  UPDATE public.feedback_submissions
  SET category = p_category,
      item_part = v_part,
      level = p_level
  WHERE id = p_submission_id
    AND submission_type = 'add_item'
    AND status IN ('pending','in_review','revision');

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Submission not found or cannot be edited';
  END IF;

  RETURN pg_catalog.jsonb_build_object(
    'success',true,
    'category',p_category,
    'item_part',v_part,
    'level',p_level
  );
END;
$function$

COMMIT;

-- Verify columns and RPC definitions after running.
SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN ('feedback_submissions','items')
  AND column_name='level';

SELECT p.proname, pg_get_functiondef(p.oid)
FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname='public'
  AND p.proname IN ('admin_review_submission','admin_update_submission_classification');
