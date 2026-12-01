-- PulsoLab: link package images and enforce account access.
-- No payment provider is connected and no entitlements are granted.
begin;

do $$
begin
  if not exists (
    select 1 from storage.buckets
    where id = 'ecg-images' and public = false
  ) then
    raise exception 'The ecg-images bucket must exist and be private.';
  end if;

  if (select count(*) from public.ecg_cases
      where package_id = 'ecg-extra-7') <> 7 then
    raise exception 'Expected seven additional cases.';
  end if;

  if (select count(*) from storage.objects
      where bucket_id = 'ecg-images'
        and name in ('case-04.png', 'case-05.png', 'case-06.png',
                     'case-07.png', 'case-08.png', 'case-09.png',
                     'case-10.png')) <> 7 then
    raise exception 'Upload the seven additional images first.';
  end if;
end;
$$;

-- Central access rule. The user identity always comes from Auth.
create or replace function public.can_access_ecg_case(p_case_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1 from public.ecg_cases as c
    where c.id = p_case_id
      and c.is_published = true
      and (
        c.is_free = true
        or exists (
          select 1
          from public.package_entitlements as e
          join public.case_packages as p on p.id = e.package_id
          where e.user_id = auth.uid()
            and e.package_id = c.package_id
            and p.is_visible = true
            and e.revoked_at is null
            and e.granted_at <= now()
            and (
              (e.access_type = 'demo' and e.expires_at > now())
              or (
                e.access_type = 'verified_purchase'
                and e.verified_at is not null
                and e.payment_reference is not null
                and e.expires_at is null
              )
            )
        )
      )
  );
$$;

revoke all privileges on function public.can_access_ecg_case(uuid)
from public, anon, authenticated;
grant execute on function public.can_access_ecg_case(uuid)
to authenticated;

-- Replace the previous free-only policies.
drop policy "Read published free cases" on public.ecg_cases;
create policy "Read accessible published cases"
on public.ecg_cases for select to authenticated
using (public.can_access_ecg_case(id));

drop policy "Read options for accessible cases" on public.case_options;
create policy "Read options for accessible cases"
on public.case_options for select to authenticated
using (public.can_access_ecg_case(case_id));

drop policy "Read images for published free cases" on storage.objects;
create policy "Read images for accessible cases"
on storage.objects for select to authenticated
using (
  bucket_id = 'ecg-images'
  and exists (
    select 1 from public.ecg_cases as c
    where c.image_path = storage.objects.name
      and public.can_access_ecg_case(c.id)
  )
);

-- Single-question feedback now supports authorized package cases.
create or replace function public.check_ecg_answer(
  p_case_id uuid,
  p_question_type text,
  p_option_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  answer_key private.case_answers%rowtype;
  correct_option_id uuid;
  correct_label text;
  explanation text;
begin
  if auth.uid() is null then
    raise exception 'Please sign in before checking an answer.';
  end if;

  if not public.can_access_ecg_case(p_case_id) then
    raise exception 'This case is not available for this account.';
  end if;

  if p_question_type is null
    or p_question_type not in ('problem', 'action', 'quality') then
    raise exception 'Invalid question type.';
  end if;

  if not exists (
    select 1 from public.case_options
    where id = p_option_id and case_id = p_case_id
      and question_type = p_question_type
  ) then
    raise exception 'Select a valid option for this question.';
  end if;

  select * into answer_key from private.case_answers
  where case_id = p_case_id;
  if not found then
    raise exception 'Feedback is not available for this case.';
  end if;

  case p_question_type
    when 'problem' then
      correct_option_id := answer_key.correct_problem_option_id;
      explanation := answer_key.problem_feedback;
    when 'action' then
      correct_option_id := answer_key.correct_action_option_id;
      explanation := answer_key.action_feedback;
    when 'quality' then
      correct_option_id := answer_key.correct_quality_option_id;
      explanation := answer_key.quality_feedback;
  end case;

  select label into correct_label from public.case_options
  where id = correct_option_id and case_id = p_case_id
    and question_type = p_question_type;
  if not found or explanation is null then
    raise exception 'Feedback configuration is incomplete.';
  end if;

  return jsonb_build_object(
    'question_type', p_question_type,
    'is_correct', p_option_id = correct_option_id,
    'correct_answer', correct_label,
    'feedback', explanation
  );
end;
$$;

-- Final evaluation rechecks access and all three answers on the server.
create or replace function public.submit_ecg_attempt(
  p_case_id uuid,
  p_problem_option_id uuid,
  p_action_option_id uuid,
  p_quality_option_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid;
  problem_result jsonb;
  action_result jsonb;
  quality_result jsonb;
  problem_correct boolean;
  action_correct boolean;
  quality_correct boolean;
  final_score integer;
  final_feedback text;
  saved_attempt public.attempts%rowtype;
begin
  current_user_id := auth.uid();
  if current_user_id is null then
    raise exception 'Please sign in before submitting an answer.';
  end if;

  problem_result := public.check_ecg_answer(
    p_case_id, 'problem', p_problem_option_id);
  action_result := public.check_ecg_answer(
    p_case_id, 'action', p_action_option_id);
  quality_result := public.check_ecg_answer(
    p_case_id, 'quality', p_quality_option_id);

  problem_correct := (problem_result->>'is_correct')::boolean;
  action_correct := (action_result->>'is_correct')::boolean;
  quality_correct := (quality_result->>'is_correct')::boolean;

  final_score :=
    (case when problem_correct then 1 else 0 end)
    + (case when action_correct then 1 else 0 end)
    + (case when quality_correct then 1 else 0 end);

  final_feedback :=
    'Problem identification: '
    || (case when problem_correct then 'correct. ' else 'incorrect. ' end)
    || (problem_result->>'feedback')
    || ' Corrective action: '
    || (case when action_correct then 'correct. ' else 'incorrect. ' end)
    || (action_result->>'feedback')
    || ' Quality check: '
    || (case when quality_correct then 'correct. ' else 'incorrect. ' end)
    || (quality_result->>'feedback');

  insert into public.attempts (
    user_id, case_id, problem_option_id, action_option_id,
    quality_option_id, score, max_score, feedback
  ) values (
    current_user_id, p_case_id, p_problem_option_id,
    p_action_option_id, p_quality_option_id, final_score, 3, final_feedback
  ) returning * into saved_attempt;

  return jsonb_build_object(
    'attempt_id', saved_attempt.id,
    'case_id', saved_attempt.case_id,
    'score', saved_attempt.score,
    'max_score', saved_attempt.max_score,
    'problem_correct', problem_correct,
    'action_correct', action_correct,
    'quality_correct', quality_correct,
    'feedback', saved_attempt.feedback,
    'created_at', saved_attempt.created_at
  );
end;
$$;

revoke all privileges on function public.check_ecg_answer(uuid, text, uuid)
from public, anon, authenticated;
grant execute on function public.check_ecg_answer(uuid, text, uuid)
to authenticated;

revoke all privileges on function public.submit_ecg_attempt(uuid, uuid, uuid, uuid)
from public, anon, authenticated;
grant execute on function public.submit_ecg_attempt(uuid, uuid, uuid, uuid)
to authenticated;

-- Link and publish only after permissions and evaluation have been updated.
do $$
declare
  updated_cases integer;
begin
  update public.ecg_cases as c
  set image_path = images.file_name, is_published = true
  from (values
    ('Case 04', 'case-04.png'), ('Case 05', 'case-05.png'),
    ('Case 06', 'case-06.png'), ('Case 07', 'case-07.png'),
    ('Case 08', 'case-08.png'), ('Case 09', 'case-09.png'),
    ('Case 10', 'case-10.png')
  ) as images(case_title, file_name)
  where c.title = images.case_title and c.package_id = 'ecg-extra-7'
    and c.is_free = false;
  get diagnostics updated_cases = row_count;
  if updated_cases <> 7 then
    raise exception 'Expected exactly seven matching package cases.';
  end if;
end;
$$;

notify pgrst, 'reload schema';
commit;

select title, image_path, is_free, is_published
from public.ecg_cases
where package_id = 'ecg-extra-7'
order by display_order;
