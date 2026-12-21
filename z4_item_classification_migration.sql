-- Z4 CODEX: add Item Part classification and admin editing workflow
BEGIN;
ALTER TABLE public.feedback_submissions ADD COLUMN IF NOT EXISTS item_part text;
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS item_part text;

ALTER TABLE public.feedback_submissions DROP CONSTRAINT IF EXISTS feedback_submissions_item_part_check;
UPDATE public.feedback_submissions SET item_part = NULL WHERE item_part = 'set';
ALTER TABLE public.feedback_submissions ADD CONSTRAINT feedback_submissions_item_part_check
  CHECK (item_part IS NULL OR item_part IN ('hair','face','top','gloves','pants','shoes','accs','back','ring'));

ALTER TABLE public.items DROP CONSTRAINT IF EXISTS items_item_part_check;
UPDATE public.items SET item_part = NULL WHERE item_part = 'set';
ALTER TABLE public.items ADD CONSTRAINT items_item_part_check
  CHECK (item_part IS NULL OR item_part IN ('hair','face','top','gloves','pants','shoes','accs','back','ring'));
COMMIT;

-- Admin-only RPC: save category and item part before review/publishing.
CREATE OR REPLACE FUNCTION public.admin_update_submission_classification(
  p_submission_id uuid, p_category text, p_item_part text
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.admin_roles ar
    WHERE ar.user_id = auth.uid() AND ar.role IN ('owner','admin','editor','reviewer')
  ) THEN RAISE EXCEPTION 'Admin permission required'; END IF;
  IF p_category NOT IN ('Normal','DE','Set') THEN RAISE EXCEPTION 'Invalid item category'; END IF;
  IF p_item_part NOT IN ('hair','face','top','gloves','pants','shoes','accs','back','ring') THEN
    RAISE EXCEPTION 'Invalid item part';
  END IF;
  UPDATE public.feedback_submissions
  SET category=p_category, item_part=p_item_part
  WHERE id=p_submission_id AND submission_type='add_item'
    AND status IN ('pending','in_review','revision');
  IF NOT FOUND THEN RAISE EXCEPTION 'Submission not found or cannot be edited'; END IF;
  RETURN pg_catalog.jsonb_build_object('success',true,'category',p_category,'item_part',p_item_part);
END;
$function$;
REVOKE ALL ON FUNCTION public.admin_update_submission_classification(uuid,text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_submission_classification(uuid,text,text) TO authenticated;

-- Replace review function: persist item_part to public.items while retaining role checks.
CREATE OR REPLACE FUNCTION public.admin_review_submission(
  p_submission_id uuid, p_status text, p_note text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog
AS $function$
DECLARE
  v_submission public.feedback_submissions%ROWTYPE;
  v_item_id uuid;
  v_path text;
  v_order bigint;
  v_can_publish boolean;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.admin_roles ar
    WHERE ar.user_id=auth.uid() AND ar.role IN ('owner','admin','editor','reviewer')
  ) THEN RAISE EXCEPTION 'Admin permission required'; END IF;
  SELECT EXISTS (
    SELECT 1 FROM public.admin_roles ar
    WHERE ar.user_id=auth.uid() AND ar.role IN ('owner','admin')
  ) INTO v_can_publish;
  IF p_status IS NULL OR p_status NOT IN ('in_review','revision','approved','rejected','reviewed') THEN
    RAISE EXCEPTION 'Invalid review status';
  END IF;
  SELECT * INTO v_submission FROM public.feedback_submissions
  WHERE id=p_submission_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Submission not found'; END IF;

  IF v_submission.submission_type='add_item' THEN
    IF p_status='reviewed' THEN RAISE EXCEPTION 'Item submissions cannot use reviewed status'; END IF;
    IF p_status='approved' AND NOT v_can_publish THEN RAISE EXCEPTION 'Only Owner/Admin can publish items'; END IF;
    IF p_status='approved' THEN
      IF v_submission.item_name IS NULL OR pg_catalog.btrim(v_submission.item_name)='' THEN
        RAISE EXCEPTION 'Item name is required';
      END IF;
      IF v_submission.category IS NULL OR v_submission.category NOT IN ('Normal','DE','Set') THEN
        RAISE EXCEPTION 'Item category must be Normal, DE or Set';
      END IF;
      IF v_submission.item_part IS NULL OR v_submission.item_part NOT IN ('hair','face','top','gloves','pants','shoes','accs','back','ring') THEN
        RAISE EXCEPTION 'Item part must be selected';
      END IF;
      SELECT id INTO v_item_id FROM public.items WHERE source_submission_id=p_submission_id;
      IF v_item_id IS NULL THEN
        INSERT INTO public.items(name,description,category,item_part,status,source_submission_id)
        VALUES (
          pg_catalog.btrim(v_submission.item_name),
          NULLIF(pg_catalog.btrim(v_submission.message),''),
          v_submission.category,v_submission.item_part,'published',p_submission_id
        ) RETURNING id INTO v_item_id;
        INSERT INTO public.item_stats(
          item_id,hit_atk,grip_atk,team_atk,double_atk,special_atk,
          hit_def,grip_def,team_def,double_def,special_def,hp,sp,cri,cri_dmg
        ) VALUES (
          v_item_id,COALESCE(v_submission.hit_atk,0),COALESCE(v_submission.grip_atk,0),
          COALESCE(v_submission.team_atk,0),COALESCE(v_submission.double_atk,0),COALESCE(v_submission.special_atk,0),
          COALESCE(v_submission.hit_def,0),COALESCE(v_submission.grip_def,0),COALESCE(v_submission.team_def,0),
          COALESCE(v_submission.double_def,0),COALESCE(v_submission.special_def,0),COALESCE(v_submission.hp,0),
          COALESCE(v_submission.sp,0),COALESCE(v_submission.cri,0),COALESCE(v_submission.cri_dmg,0)
        );
        IF COALESCE(pg_catalog.array_length(v_submission.image_paths,1),0)>0 THEN
          FOR v_path,v_order IN
            SELECT path,ordinality FROM pg_catalog.unnest(v_submission.image_paths)
            WITH ORDINALITY AS paths(path,ordinality)
          LOOP
            INSERT INTO public.item_images(item_id,storage_path,sort_order,is_primary)
            VALUES(v_item_id,v_path,v_order::integer,v_order=1)
            ON CONFLICT(item_id,storage_path) DO NOTHING;
          END LOOP;
        END IF;
      END IF;
    END IF;
  ELSE
    IF p_status='approved' THEN RAISE EXCEPTION 'Feedback cannot be approved as an item'; END IF;
  END IF;

  UPDATE public.feedback_submissions SET
    status=p_status,
    admin_note=NULLIF(pg_catalog.btrim(COALESCE(p_note,'')),''),
    reviewed_by=auth.uid(), reviewed_at=pg_catalog.now()
  WHERE id=p_submission_id;
  RETURN pg_catalog.jsonb_build_object('success',true,'status',p_status,'item_id',v_item_id);
END;
$function$;
REVOKE ALL ON FUNCTION public.admin_review_submission(uuid,text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_review_submission(uuid,text,text) TO authenticated;
