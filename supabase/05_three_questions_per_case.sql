begin;

-- Permitir una tercera categoría de pregunta.
alter table public.case_options
drop constraint case_options_question_type_check;

alter table public.case_options
add constraint case_options_question_type_check
check (question_type in ('problem', 'action', 'quality'));

-- Añadir el texto de la tercera pregunta.
alter table public.ecg_cases
add column quality_question text not null default
'What should you do before accepting this recording for interpretation?';

-- Añadir tres opciones a cada caso gratuito.
insert into public.case_options (
  case_id,
  question_type,
  label,
  display_order
)
select
  c.id,
  'quality',
  options.label,
  options.option_order
from public.ecg_cases as c
cross join (
  values
    (
      1,
      'Accept the original recording without checking signal quality.'
    ),
    (
      2,
      'Repeat the recording after correcting the acquisition problem, '
      'then check that the new signal has adequate quality.'
    ),
    (
      3,
      'Confirm a cardiac diagnosis using the artifact alone.'
    )
) as options(option_order, label)
where c.is_free = true
  and c.title in ('Case 01', 'Case 02', 'Case 03');

-- Guardar la tercera respuesta en la sección protegida.
alter table private.case_answers
add column correct_quality_option_id uuid
references public.case_options(id);

update private.case_answers as a
set correct_quality_option_id = o.id
from public.case_options as o
where o.case_id = a.case_id
  and o.question_type = 'quality'
  and o.display_order = 2;

alter table private.case_answers
alter column correct_quality_option_id set not null;

-- Conservar los intentos anteriores sobre dos puntos.
alter table public.attempts
add column max_score integer not null default 2;

-- Los nuevos intentos tendrán un máximo de tres puntos.
alter table public.attempts
alter column max_score set default 3;

alter table public.attempts
add column quality_option_id uuid
references public.case_options(id);

alter table public.attempts
drop constraint attempts_score_check;

alter table public.attempts
add constraint attempts_score_check
check (
  max_score in (2, 3)
  and score between 0 and max_score
);

alter table public.attempts
add constraint attempts_quality_required_check
check (
  max_score = 2
  or quality_option_id is not null
);

-- Retirar la versión que aceptaba solo dos respuestas.
drop function public.submit_ecg_attempt(uuid, uuid, uuid);

-- Crear la versión de tres respuestas.
create function public.submit_ecg_attempt(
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
  answer_key private.case_answers%rowtype;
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

  if not exists (
    select 1
    from public.ecg_cases
    where id = p_case_id
      and is_free = true
      and is_published = true
  ) then
    raise exception 'This case is not available.';
  end if;

  -- Comprobar las tres opciones recibidas.
  if not exists (
    select 1
    from public.case_options
    where id = p_problem_option_id
      and case_id = p_case_id
      and question_type = 'problem'
  ) then
    raise exception 'Select a valid answer for the problem question.';
  end if;

  if not exists (
    select 1
    from public.case_options
    where id = p_action_option_id
      and case_id = p_case_id
      and question_type = 'action'
  ) then
    raise exception 'Select a valid corrective action.';
  end if;

  if not exists (
    select 1
    from public.case_options
    where id = p_quality_option_id
      and case_id = p_case_id
      and question_type = 'quality'
  ) then
    raise exception 'Select a valid answer for the quality question.';
  end if;

  select *
  into answer_key
  from private.case_answers
  where case_id = p_case_id;

  if not found then
    raise exception 'Evaluation is not available for this case.';
  end if;

  -- Comprobar la configuración protegida del caso.
  if not exists (
    select 1
    from public.case_options
    where id = answer_key.correct_problem_option_id
      and case_id = p_case_id
      and question_type = 'problem'
  ) or not exists (
    select 1
    from public.case_options
    where id = answer_key.correct_action_option_id
      and case_id = p_case_id
      and question_type = 'action'
  ) or not exists (
    select 1
    from public.case_options
    where id = answer_key.correct_quality_option_id
      and case_id = p_case_id
      and question_type = 'quality'
  ) then
    raise exception 'This case requires an evaluation configuration review.';
  end if;

  problem_correct :=
    p_problem_option_id = answer_key.correct_problem_option_id;

  action_correct :=
    p_action_option_id = answer_key.correct_action_option_id;

  quality_correct :=
    p_quality_option_id = answer_key.correct_quality_option_id;

  final_score :=
    (case when problem_correct then 1 else 0 end)
    + (case when action_correct then 1 else 0 end)
    + (case when quality_correct then 1 else 0 end);

  final_feedback :=
    (case
      when problem_correct then 'Problem identification: correct. '
      else 'Problem identification: incorrect. '
    end)
    || (case
      when action_correct then 'Corrective action: correct. '
      else 'Corrective action: incorrect. '
    end)
    || (case
      when quality_correct then 'Quality check: correct. '
      else 'Quality check: incorrect. '
    end)
    || answer_key.explanation
    || ' Before accepting a recording for interpretation, '
       'correct the acquisition problem, repeat the recording, '
       'and verify the quality of the new signal.';

  insert into public.attempts (
    user_id,
    case_id,
    problem_option_id,
    action_option_id,
    quality_option_id,
    score,
    max_score,
    feedback
  )
  values (
    current_user_id,
    p_case_id,
    p_problem_option_id,
    p_action_option_id,
    p_quality_option_id,
    final_score,
    3,
    final_feedback
  )
  returning * into saved_attempt;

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

-- Mantener la evaluación restringida a usuarios con sesión.
revoke all privileges on function public.submit_ecg_attempt(
  uuid, uuid, uuid, uuid
) from public, anon, authenticated;

grant execute on function public.submit_ecg_attempt(
  uuid, uuid, uuid, uuid
) to authenticated;

commit;

-- Comprobar las opciones por caso.
select
  c.title,
  count(*) filter (
    where o.question_type = 'problem'
  ) as problem_options,
  count(*) filter (
    where o.question_type = 'action'
  ) as action_options,
  count(*) filter (
    where o.question_type = 'quality'
  ) as quality_options
from public.ecg_cases as c
join public.case_options as o on o.case_id = c.id
where c.is_free = true
group by c.id, c.title, c.display_order
order by c.display_order;