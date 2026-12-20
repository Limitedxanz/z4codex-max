-- Z4 CODEX: แยกไอเทม Normal / DE
-- รันใน Supabase SQL Editor ก่อน deploy ไฟล์ HTML ชุดที่แก้ไข

ALTER TABLE public.feedback_submissions
  ADD COLUMN IF NOT EXISTS category text;

ALTER TABLE public.items
  ADD COLUMN IF NOT EXISTS category text;

-- จำกัดค่าประเภทที่รองรับ (รองรับการรันซ้ำ)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'items_category_check'
      AND conrelid = 'public.items'::regclass
  ) THEN
    ALTER TABLE public.items
      ADD CONSTRAINT items_category_check
      CHECK (category IS NULL OR category IN ('Normal', 'DE'));
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'feedback_submissions_category_check'
      AND conrelid = 'public.feedback_submissions'::regclass
  ) THEN
    ALTER TABLE public.feedback_submissions
      ADD CONSTRAINT feedback_submissions_category_check
      CHECK (category IS NULL OR category IN ('Normal', 'DE'));
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS items_published_category_idx
  ON public.items (category, status);

-- Replace the review function so an approved submission creates an item
-- in the category selected by the submitter.
CREATE OR REPLACE FUNCTION public.admin_review_submission(
  p_submission_id uuid,
  p_status text,
  p_note text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth'
AS $function$
declare
  v_submission public.feedback_submissions%rowtype;
  v_item_id uuid;
  v_path text;
  v_order bigint;
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  if not exists (
    select 1 from public.admin_roles ar
    where ar.user_id = auth.uid()
      and ar.role in ('owner', 'admin', 'editor', 'reviewer')
  ) then
    raise exception 'Admin permission required';
  end if;

  if p_status not in ('in_review', 'revision', 'approved', 'rejected', 'reviewed') then
    raise exception 'Invalid review status';
  end if;

  select * into v_submission
  from public.feedback_submissions
  where id = p_submission_id
  for update;

  if not found then
    raise exception 'Submission not found';
  end if;

  if v_submission.submission_type = 'add_item' then
    if p_status = 'reviewed' then
      raise exception 'Item submissions cannot use reviewed status';
    end if;

    if p_status = 'approved' then
      if v_submission.item_name is null or btrim(v_submission.item_name) = '' then
        raise exception 'Item name is required';
      end if;
      if v_submission.category is null or v_submission.category not in ('Normal', 'DE') then
        raise exception 'Item category must be Normal or DE';
      end if;

      select id into v_item_id
      from public.items
      where source_submission_id = p_submission_id;

      if v_item_id is null then
        insert into public.items (name, description, category, status, source_submission_id)
        values (
          btrim(v_submission.item_name),
          nullif(btrim(v_submission.message), ''),
          v_submission.category,
          'published',
          p_submission_id
        )
        returning id into v_item_id;

        insert into public.item_stats (
          item_id, hit_atk, grip_atk, team_atk, double_atk, special_atk,
          hit_def, grip_def, team_def, double_def, special_def,
          hp, sp, cri, cri_dmg
        ) values (
          v_item_id,
          coalesce(v_submission.hit_atk, 0), coalesce(v_submission.grip_atk, 0),
          coalesce(v_submission.team_atk, 0), coalesce(v_submission.double_atk, 0),
          coalesce(v_submission.special_atk, 0), coalesce(v_submission.hit_def, 0),
          coalesce(v_submission.grip_def, 0), coalesce(v_submission.team_def, 0),
          coalesce(v_submission.double_def, 0), coalesce(v_submission.special_def, 0),
          coalesce(v_submission.hp, 0), coalesce(v_submission.sp, 0),
          coalesce(v_submission.cri, 0), coalesce(v_submission.cri_dmg, 0)
        );

        if coalesce(array_length(v_submission.image_paths, 1), 0) > 0 then
          for v_path, v_order in
            select path, ordinality
            from unnest(v_submission.image_paths) with ordinality as paths(path, ordinality)
          loop
            insert into public.item_images (item_id, storage_path, sort_order, is_primary)
            values (v_item_id, v_path, v_order::integer, v_order = 1)
            on conflict (item_id, storage_path) do nothing;
          end loop;
        end if;
      end if;
    end if;
  else
    if p_status in ('approved', 'revision', 'in_review') then
      if p_status = 'approved' then
        raise exception 'Feedback cannot be approved as an item';
      end if;
    end if;
  end if;

  update public.feedback_submissions
  set status = p_status,
      admin_note = nullif(btrim(coalesce(p_note, '')), ''),
      reviewed_by = auth.uid(),
      reviewed_at = now()
  where id = p_submission_id;

  return jsonb_build_object('success', true, 'status', p_status, 'item_id', v_item_id);
end;
$function$;

-- หมายเหตุ: กำหนด category ให้ไอเทมเดิมที่มีอยู่ก่อนเปิดใช้ตัวกรอง
-- ตัวอย่าง (แก้เงื่อนไขให้ตรงกับข้อมูลจริงก่อนรัน):
-- UPDATE public.items SET category = 'DE' WHERE category IS NULL AND ...;
