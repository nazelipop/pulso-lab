begin;

-- Sección privada para las respuestas y explicaciones.
create schema if not exists private;

revoke all on schema private
from public, anon, authenticated;

create table private.case_answers (
  case_id uuid primary key references public.ecg_cases(id),
  correct_problem_option_id uuid not null
    references public.case_options(id),
  correct_action_option_id uuid not null
    references public.case_options(id),
  explanation text not null
);

alter table private.case_answers enable row level security;

revoke all privileges on table private.case_answers
from public, anon, authenticated;

-- Crear los tres casos, sus opciones y sus respuestas.
do $$
declare
  case_data record;
  new_case_id uuid;
  problem_answer_id uuid;
  action_answer_id uuid;
begin
  for case_data in
    select *
    from (
      values
      (
        1,
        'Case 01',
        'A synthetic ECG recorded during a training session shows '
        'a slow upward and downward shift of the baseline. '
        'The learner is asked to review acquisition quality.',
        'The slow baseline drift is consistent with baseline wander. '
        'For this training scenario, check electrode contact and '
        'reduce movement before repeating the recording. '
        'This exercise does not establish a clinical diagnosis.'
      ),
      (
        2,
        'Case 02',
        'A synthetic ECG recorded during a training session shows '
        'a regular, rapid oscillation superimposed on the signal. '
        'Nearby electrical equipment is part of the scenario.',
        'The regular oscillation in this synthetic case represents '
        'power-line interference. Check the recording setup, '
        'electrode contact, and nearby sources of electrical '
        'interference according to equipment instructions. '
        'Repeat the recording after correcting the setup. '
        'Do not alter protective electrical connections.'
      ),
      (
        3,
        'Case 03',
        'A synthetic ECG recorded during a training session shows '
        'bursts of irregular high-frequency noise while the '
        'simulated subject is tensing their arms.',
        'The noise bursts associated with muscle tension are '
        'consistent with muscle artifact. Ask the subject to '
        'relax and support their limbs, then repeat the recording. '
        'This exercise concerns acquisition quality, '
        'not the diagnosis of a cardiac condition.'
      )
    ) as cases(case_number, title, description, explanation)
  loop

    insert into public.ecg_cases (
      title,
      description,
      problem_question,
      action_question,
      is_free,
      is_published,
      display_order
    )
    values (
      case_data.title,
      case_data.description,
      'Which acquisition problem best explains this signal?',
      'Which corrective action is most appropriate for this scenario?',
      true,
      false,
      case_data.case_number
    )
    returning id into new_case_id;

    -- Las opciones no contienen un indicador de respuesta correcta.
    insert into public.case_options (
      case_id,
      question_type,
      label,
      display_order
    )
    values
      (
        new_case_id,
        'problem',
        'Baseline wander',
        1
      ),
      (
        new_case_id,
        'problem',
        'Power-line interference',
        2
      ),
      (
        new_case_id,
        'problem',
        'Muscle artifact',
        3
      ),
      (
        new_case_id,
        'action',
        'Check electrode contact and reduce movement, '
        'then repeat the recording.',
        1
      ),
      (
        new_case_id,
        'action',
        'Check electrode contact and nearby sources of '
        'electrical interference according to equipment '
        'instructions, then repeat the recording.',
        2
      ),
      (
        new_case_id,
        'action',
        'Ask the subject to relax and support their limbs, '
        'then repeat the recording.',
        3
      );

    select id
    into strict problem_answer_id
    from public.case_options
    where case_id = new_case_id
      and question_type = 'problem'
      and display_order = case_data.case_number;

    select id
    into strict action_answer_id
    from public.case_options
    where case_id = new_case_id
      and question_type = 'action'
      and display_order = case_data.case_number;

    insert into private.case_answers (
      case_id,
      correct_problem_option_id,
      correct_action_option_id,
      explanation
    )
    values (
      new_case_id,
      problem_answer_id,
      action_answer_id,
      case_data.explanation
    );

  end loop;
end;
$$;

commit;

-- Comprobación de la carga.
select 'Cases' as item, count(*) as total
from public.ecg_cases

union all

select 'Options', count(*)
from public.case_options

union all

select 'Protected answers', count(*)
from private.case_answers;