begin;

-- Explicaciones separadas para no adelantar otras respuestas.
alter table private.case_answers
add column problem_feedback text,
add column action_feedback text,
add column quality_feedback text;

update private.case_answers as a
set
  problem_feedback = case c.title
    when 'Case 01' then
      'The slow upward and downward baseline drift in this '
      'synthetic signal represents baseline wander.'
    when 'Case 02' then
      'The regular rapid oscillation added to this synthetic '
      'signal represents power-line interference.'
    when 'Case 03' then
      'The irregular noise bursts during simulated muscle '
      'tension represent muscle artifact.'
  end,

  action_feedback = case c.title
    when 'Case 01' then
      'For this scenario, check electrode contact and reduce '
      'movement before repeating the recording.'
    when 'Case 02' then
      'Check electrode contact and nearby sources of electrical '
      'interference according to equipment instructions. '
      'Do not alter protective electrical connections.'
    when 'Case 03' then
      'Ask the subject to relax and support their limbs '
      'before repeating the recording.'
  end,

  quality_feedback =
    'After correcting the acquisition problem, repeat the '
    'recording and check the quality of the new signal. '
    'An artifact alone does not establish a cardiac diagnosis.'

from public.ecg_cases as c
where c.id = a.case_id
  and c.title in ('Case 01', 'Case 02', 'Case 03');

create function public.check_ecg_answer(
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
  answer_correct boolean;
begin
  if auth.uid() is null then
    raise exception 'Please sign in before checking an answer.';
  end if;

  if p_question_type is null
    or p_question_type not in ('problem', 'action', 'quality')
  then
    raise exception 'Invalid question type.';
  end if;

  if not exists (
    select 1
    from public.ecg_cases
    where id = p_case_id
      and is_free = true
      and is_published = true
  ) then
    raise exception 'This case is not available.';
  end if;

  if not exists (
    select 1
    from public.case_options
    where id = p_option_id
      and case_id = p_case_id
      and question_type = p_question_type
  ) then
    raise exception 'Select a valid option for this question.';
  end if;

  select *
  into answer_key
  from private.case_answers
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

  select label
  into correct_label
  from public.case_options
  where id = correct_option_id
    and case_id = p_case_id
    and question_type = p_question_type;

  if not found or explanation is null then
    raise exception 'Feedback configuration is incomplete.';
  end if;

  answer_correct := p_option_id = correct_option_id;

  return jsonb_build_object(
    'question_type', p_question_type,
    'is_correct', answer_correct,
    'correct_answer', correct_label,
    'feedback', explanation
  );
end;
$$;

revoke all privileges on function public.check_ecg_answer(
  uuid, text, uuid
) from public, anon, authenticated;

grant execute on function public.check_ecg_answer(
  uuid, text, uuid
) to authenticated;

commit;

select routine_name, data_type
from information_schema.routines
where routine_schema = 'public'
  and routine_name = 'check_ecg_answer';