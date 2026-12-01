begin;

create or replace function public.submit_ecg_attempt(
  p_case_id uuid,
  p_problem_option_id uuid,
  p_action_option_id uuid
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
  final_score integer;
  final_feedback text;
  saved_attempt public.attempts%rowtype;
begin
  -- La identidad proviene de la sesión, no de Flutter.
  current_user_id := auth.uid();

  if current_user_id is null then
    raise exception 'Please sign in before submitting an answer.';
  end if;

  -- Por ahora, solo admitir casos gratuitos publicados.
  if not exists (
    select 1
    from public.ecg_cases
    where id = p_case_id
      and is_free = true
      and is_published = true
  ) then
    raise exception 'This case is not available.';
  end if;

  -- Verificar que cada opción pertenece al caso y pregunta.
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

  -- Consultar las respuestas protegidas.
  select *
  into answer_key
  from private.case_answers
  where case_id = p_case_id;

  if not found then
    raise exception 'Evaluation is not available for this case.';
  end if;

  -- Comprobar también la configuración de las respuestas.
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
  ) then
    raise exception 'This case requires an evaluation configuration review.';
  end if;

  problem_correct :=
    p_problem_option_id = answer_key.correct_problem_option_id;

  action_correct :=
    p_action_option_id = answer_key.correct_action_option_id;

  final_score :=
    (case when problem_correct then 1 else 0 end)
    + (case when action_correct then 1 else 0 end);

  final_feedback :=
    (case
      when problem_correct then 'Problem identification: correct. '
      else 'Problem identification: incorrect. '
    end)
    || (case
      when action_correct then 'Corrective action: correct. '
      else 'Corrective action: incorrect. '
    end)
    || answer_key.explanation;

  -- El servidor asigna el usuario y el puntaje.
  insert into public.attempts (
    user_id,
    case_id,
    problem_option_id,
    action_option_id,
    score,
    feedback
  )
  values (
    current_user_id,
    p_case_id,
    p_problem_option_id,
    p_action_option_id,
    final_score,
    final_feedback
  )
  returning * into saved_attempt;

  -- Devolver el resultado después de guardar el intento.
  return jsonb_build_object(
    'attempt_id', saved_attempt.id,
    'case_id', saved_attempt.case_id,
    'score', saved_attempt.score,
    'max_score', 2,
    'problem_correct', problem_correct,
    'action_correct', action_correct,
    'feedback', saved_attempt.feedback,
    'created_at', saved_attempt.created_at
  );
end;
$$;

-- Solo los usuarios con sesión pueden ejecutar esta función.
revoke all privileges on function public.submit_ecg_attempt(
  uuid, uuid, uuid
) from public, anon, authenticated;

grant execute on function public.submit_ecg_attempt(
  uuid, uuid, uuid
) to authenticated;

commit;

-- Comprobar que la función existe.
select routine_name, data_type
from information_schema.routines
where routine_schema = 'public'
  and routine_name = 'submit_ecg_attempt';