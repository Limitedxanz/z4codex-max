-- Z4 CODEX: Admin editing for pending submissions and published items
-- Run this in Supabase SQL Editor after backing up the database.
-- Only authenticated users with an assigned Z4 admin role can execute these RPCs.

BEGIN;

CREATE OR REPLACE FUNCTION public.admin_update_submission_content(
  p_submission_id uuid,
  p_item_name text,
  p_stats jsonb DEFAULT '{}'::jsonb,
  p_image_paths text[] DEFAULT ARRAY[]::text[]
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  v_row public.feedback_submissions%ROWTYPE;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.admin_roles ar
    WHERE ar.user_id = auth.uid() AND ar.role IN ('owner','admin','editor')
  ) THEN RAISE EXCEPTION 'Admin permission required'; END IF;

  SELECT * INTO v_row FROM public.feedback_submissions
  WHERE id = p_submission_id AND submission_type = 'add_item'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Item submission not found'; END IF;
  IF v_row.status NOT IN ('pending','in_review','revision') THEN
    RAISE EXCEPTION 'Only pending submissions can be edited here';
  END IF;
  IF p_item_name IS NULL OR pg_catalog.btrim(p_item_name) = '' THEN
    RAISE EXCEPTION 'Item name is required';
  END IF;
  IF p_image_paths IS NULL OR pg_catalog.cardinality(p_image_paths) > 20 THEN
    RAISE EXCEPTION 'Invalid image list';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_catalog.unnest(p_image_paths) AS u(path) WHERE u.path IS NULL OR u.path NOT LIKE 'new-items/%') THEN
    RAISE EXCEPTION 'Invalid image storage path';
  END IF;

  UPDATE public.feedback_submissions SET
    item_name = pg_catalog.btrim(p_item_name),
    hit_atk = COALESCE((p_stats->>'hit_atk')::numeric, hit_atk),
    grip_atk = COALESCE((p_stats->>'grip_atk')::numeric, grip_atk),
    team_atk = COALESCE((p_stats->>'team_atk')::numeric, team_atk),
    double_atk = COALESCE((p_stats->>'double_atk')::numeric, double_atk),
    special_atk = COALESCE((p_stats->>'special_atk')::numeric, special_atk),
    hit_def = COALESCE((p_stats->>'hit_def')::numeric, hit_def),
    grip_def = COALESCE((p_stats->>'grip_def')::numeric, grip_def),
    team_def = COALESCE((p_stats->>'team_def')::numeric, team_def),
    double_def = COALESCE((p_stats->>'double_def')::numeric, double_def),
    special_def = COALESCE((p_stats->>'special_def')::numeric, special_def),
    hp = COALESCE((p_stats->>'hp')::numeric, hp),
    sp = COALESCE((p_stats->>'sp')::numeric, sp),
    cri = COALESCE((p_stats->>'cri')::numeric, cri),
    cri_dmg = COALESCE((p_stats->>'cri_dmg')::numeric, cri_dmg),
    d_cri = COALESCE((p_stats->>'d_cri')::numeric, d_cri),
    a_atk = COALESCE((p_stats->>'a_atk')::numeric, a_atk),
    a_def = COALESCE((p_stats->>'a_def')::numeric, a_def),
    image_paths = p_image_paths
  WHERE id = p_submission_id;

  RETURN pg_catalog.jsonb_build_object('success',true,'submission_id',p_submission_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_update_published_item(
  p_item_id uuid,
  p_name text,
  p_stats jsonb DEFAULT '{}'::jsonb,
  p_image_paths text[] DEFAULT ARRAY[]::text[]
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  v_item public.items%ROWTYPE;
  v_path text;
  v_ord integer := 0;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.admin_roles ar
    WHERE ar.user_id = auth.uid() AND ar.role IN ('owner','admin','editor')
  ) THEN RAISE EXCEPTION 'Admin permission required'; END IF;
  SELECT * INTO v_item FROM public.items WHERE id = p_item_id FOR UPDATE;
  IF NOT FOUND OR v_item.status <> 'published' THEN RAISE EXCEPTION 'Published item not found'; END IF;
  IF p_name IS NULL OR pg_catalog.btrim(p_name) = '' THEN RAISE EXCEPTION 'Item name is required'; END IF;
  IF p_image_paths IS NULL OR pg_catalog.cardinality(p_image_paths) > 20 THEN RAISE EXCEPTION 'Invalid image list'; END IF;
  IF EXISTS (SELECT 1 FROM pg_catalog.unnest(p_image_paths) AS u(path) WHERE u.path IS NULL OR u.path NOT LIKE 'new-items/%') THEN
    RAISE EXCEPTION 'Invalid image storage path';
  END IF;

  UPDATE public.items SET name = pg_catalog.btrim(p_name), updated_at = pg_catalog.now()
  WHERE id = p_item_id;

  UPDATE public.item_stats SET
    hit_atk = COALESCE((p_stats->>'hit_atk')::numeric,hit_atk),
    grip_atk = COALESCE((p_stats->>'grip_atk')::numeric,grip_atk),
    team_atk = COALESCE((p_stats->>'team_atk')::numeric,team_atk),
    double_atk = COALESCE((p_stats->>'double_atk')::numeric,double_atk),
    special_atk = COALESCE((p_stats->>'special_atk')::numeric,special_atk),
    hit_def = COALESCE((p_stats->>'hit_def')::numeric,hit_def),
    grip_def = COALESCE((p_stats->>'grip_def')::numeric,grip_def),
    team_def = COALESCE((p_stats->>'team_def')::numeric,team_def),
    double_def = COALESCE((p_stats->>'double_def')::numeric,double_def),
    special_def = COALESCE((p_stats->>'special_def')::numeric,special_def),
    hp = COALESCE((p_stats->>'hp')::numeric,hp),
    sp = COALESCE((p_stats->>'sp')::numeric,sp),
    cri = COALESCE((p_stats->>'cri')::numeric,cri),
    cri_dmg = COALESCE((p_stats->>'cri_dmg')::numeric,cri_dmg),
    d_cri = COALESCE((p_stats->>'d_cri')::numeric,d_cri),
    a_atk = COALESCE((p_stats->>'a_atk')::numeric,a_atk),
    a_def = COALESCE((p_stats->>'a_def')::numeric,a_def),
    updated_at = pg_catalog.now()
  WHERE item_id = p_item_id;

  DELETE FROM public.item_images WHERE item_id = p_item_id;
  FOREACH v_path IN ARRAY p_image_paths LOOP
    v_ord := v_ord + 1;
    INSERT INTO public.item_images(item_id,storage_path,sort_order,is_primary)
    VALUES(p_item_id,v_path,v_ord,v_ord=1);
  END LOOP;

  RETURN pg_catalog.jsonb_build_object('success',true,'item_id',p_item_id);
END;
$function$;

REVOKE ALL ON FUNCTION public.admin_update_submission_content(uuid,text,jsonb,text[]) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.admin_update_published_item(uuid,text,jsonb,text[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_submission_content(uuid,text,jsonb,text[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_update_published_item(uuid,text,jsonb,text[]) TO authenticated;

-- Admin-only deletion for objects in the item upload folder.
DROP POLICY IF EXISTS "Admins can delete submitted item images" ON storage.objects;
CREATE POLICY "Admins can delete submitted item images"
ON storage.objects FOR DELETE TO authenticated
USING (
  bucket_id = 'new-item-images'
  AND name LIKE 'new-items/%'
  AND public.is_z4_admin()
);

COMMIT;

-- Verify the functions and policy after running.
SELECT proname, pg_get_function_identity_arguments(oid)
FROM pg_proc JOIN pg_namespace n ON n.oid = pg_proc.pronamespace
WHERE n.nspname='public'
  AND proname IN ('admin_update_submission_content','admin_update_published_item');

SELECT policyname, cmd, roles
FROM pg_policies
WHERE schemaname='storage' AND tablename='objects'
  AND policyname='Admins can delete submitted item images';
