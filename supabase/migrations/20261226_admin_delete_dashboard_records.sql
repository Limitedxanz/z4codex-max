-- Z4 CODEX: Allow Owner/Admin to delete approved submissions and read Feedback.
-- Run in Supabase Dashboard > SQL Editor before deploying the updated admin.html.

create or replace function public.admin_delete_dashboard_submission(
  p_submission_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_submission public.feedback_submissions%rowtype;
  v_item_id uuid;
  v_paths text[] := array[]::text[];
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  if not exists (
    select 1
    from public.admin_roles ar
    where ar.user_id = auth.uid()
      and ar.role in ('owner', 'admin')
  ) then
    raise exception 'Owner/Admin permission required';
  end if;

  select *
    into v_submission
  from public.feedback_submissions
  where id = p_submission_id
  for update;

  if not found then
    raise exception 'Submission not found';
  end if;

  if not (
    (v_submission.submission_type = 'add_item' and v_submission.status = 'approved')
    or
    (v_submission.submission_type = 'feedback' and v_submission.status = 'reviewed')
  ) then
    raise exception 'Only approved items or read Feedback can be deleted';
  end if;

  -- Preserve paths so the caller can remove the corresponding Storage objects.
  v_paths := coalesce(v_submission.image_paths, array[]::text[]);

  if v_submission.submission_type = 'add_item' then
    select id into v_item_id
    from public.items
    where source_submission_id = p_submission_id;

    if v_item_id is not null then
      select coalesce(array_agg(distinct storage_path), array[]::text[])
        into v_paths
      from (
        select unnest(v_paths) as storage_path
        union all
        select ii.storage_path
        from public.item_images ii
        where ii.item_id = v_item_id
      ) paths
      where storage_path is not null and storage_path <> '';

      -- Child rows are removed by their item_id ON DELETE CASCADE constraints.
      delete from public.items where id = v_item_id;
    end if;
  end if;

  delete from public.feedback_submissions where id = p_submission_id;

  return jsonb_build_object(
    'success', true,
    'submission_id', p_submission_id,
    'image_paths', to_jsonb(v_paths)
  );
end;
$$;

revoke all on function public.admin_delete_dashboard_submission(uuid) from public;
grant execute on function public.admin_delete_dashboard_submission(uuid) to authenticated;
