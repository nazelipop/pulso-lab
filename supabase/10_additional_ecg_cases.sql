-- PulsoLab: seven unpublished synthetic training cases.
-- Run in Supabase SQL Editor, once. No payments or access are granted.
-- General artifact categories: https://physionet.org/content/nstdb/1.0.0/
-- Signal-quality background: https://physionet.org/content/challenge-2011/1.0.0/

begin;

do $$
declare
  case_data record;
  new_case_id uuid;
  problem_id uuid;
  action_id uuid;
  quality_id uuid;
  problem_position integer;
  action_position integer;
  quality_position integer;
  quality_answer text :=
    'Repeat the recording after correcting the acquisition problem, then check the quality of the new signal.';
  quality_explanation text :=
    'A correction does not repair the original recording. Obtain a new recording and verify its acquisition quality. This exercise does not certify clinical suitability.';
begin
  if not exists (
    select 1 from public.case_packages where id = 'ecg-extra-7'
  ) then
    raise exception 'Create the ecg-extra-7 package first.';
  end if;

  if exists (
    select 1 from public.ecg_cases where package_id = 'ecg-extra-7'
  ) then
    raise exception 'This package already contains cases. Do not repeat the seed script.';
  end if;

  for case_data in
    select * from (
      values
      (
        4,
        'A synthetic ECG shows abrupt baseline shifts when the simulated electrode cable is pulled. The connection remains present, but movement changes the electrode contact.',
        'Electrode motion artifact',
        'Stabilize the electrode and cable, check contact, and repeat the recording.',
        'The simulated cable movement produces sudden baseline disturbances. In this scenario, the acquisition problem is electrode motion artifact.',
        'Power-line interference',
        'Signal clipping'
      ),
      (
        5,
        'During a simulated recording, the trace becomes flat after three seconds. The simulator also reports LEAD OFF because an electrode was deliberately disconnected. This is a known training setup, not a real patient event.',
        'Electrode disconnection in the simulated setup',
        'Reconnect the simulated electrode, verify the connection, and acquire a new recording.',
        'The LEAD OFF indicator and the known simulated disconnection identify an acquisition failure. A flat trace alone must not be used to infer a clinical diagnosis.',
        'Muscle artifact',
        'Baseline wander'
      ),
      (
        6,
        'The synthetic acquisition model limits signal amplitude. Several peaks reach exactly the same upper limit and have flattened tops. The exercise specifies that the limit occurs during acquisition, not just on the display.',
        'Signal clipping during acquisition',
        'Check the acquisition range and settings according to equipment instructions, then repeat the recording without saturation.',
        'Flattened peaks at the acquisition limit represent clipping in this synthetic model. Changing the display alone cannot recover information lost during acquisition.',
        'Power-line interference',
        'Electrode disconnection'
      ),
      (
        7,
        'A synthetic ECG contains a larger slow baseline drift than the introductory example. The simulator associates the drift with movement during acquisition.',
        'Baseline wander',
        'Reduce movement and check electrode contact before acquiring a new recording.',
        'The slowly changing baseline represents baseline wander. This case varies the amplitude and timing of the drift for additional practice.',
        'Signal clipping',
        'Power-line interference'
      ),
      (
        8,
        'A synthetic ECG contains regular rapid oscillations mainly in the middle of the recording. The simulation introduces electrical interference during that interval.',
        'Intermittent power-line interference',
        'Check electrode contact and nearby electrical interference according to equipment instructions, then repeat the recording.',
        'The model adds periodic electrical interference during part of the trace. Its intermittent appearance does not make it a cardiac diagnosis. Do not alter protective electrical connections.',
        'Electrode disconnection',
        'Signal clipping'
      ),
      (
        9,
        'A synthetic ECG contains sustained irregular high-frequency noise while the simulated subject keeps their arms tense. This case uses a longer noise interval than the introductory exercise.',
        'Sustained muscle artifact',
        'Ask the subject to relax and support their limbs, then repeat the recording.',
        'The sustained noise is generated to represent muscle activity during tension. The scenario concerns acquisition quality and does not diagnose a movement disorder.',
        'Baseline wander only',
        'Electrode disconnection'
      ),
      (
        10,
        'A synthetic ECG combines a slow baseline drift with irregular high-frequency noise bursts. The simulation introduces both movement and muscle tension.',
        'Combined baseline wander and muscle artifact',
        'Reduce movement, support relaxed limbs, check electrode contact, and repeat the recording.',
        'This synthetic trace combines two acquisition artifacts. Slow drift and irregular noise bursts can coexist; identifying one does not account for the entire simulated disturbance.',
        'Power-line interference only',
        'Signal clipping only'
      )
    ) as cases(
      case_number, description, problem_label, action_label,
      problem_feedback, distractor_one, distractor_two
    )
  loop
    problem_position := (case_data.case_number % 3) + 1;
    action_position := ((case_data.case_number + 1) % 3) + 1;
    quality_position := ((case_data.case_number + 2) % 3) + 1;

    insert into public.ecg_cases (
      title, description, problem_question, action_question,
      quality_question, is_free, is_published, display_order, package_id
    ) values (
      'Case ' || lpad(case_data.case_number::text, 2, '0'),
      case_data.description,
      'Which acquisition problem best explains this signal and scenario?',
      'Which corrective action is most appropriate for this scenario?',
      'What should you do before accepting this recording for interpretation?',
      false, false, case_data.case_number, 'ecg-extra-7'
    ) returning id into new_case_id;

    insert into public.case_options (
      case_id, question_type, label, display_order
    ) values (
      new_case_id, 'problem', case_data.problem_label, problem_position
    ) returning id into problem_id;

    insert into public.case_options (
      case_id, question_type, label, display_order
    ) values (
      new_case_id, 'action', case_data.action_label, action_position
    ) returning id into action_id;

    insert into public.case_options (
      case_id, question_type, label, display_order
    ) values (
      new_case_id, 'quality', quality_answer, quality_position
    ) returning id into quality_id;

    insert into public.case_options (
      case_id, question_type, label, display_order
    ) values
      (new_case_id, 'problem', case_data.distractor_one,
        (problem_position % 3) + 1),
      (new_case_id, 'problem', case_data.distractor_two,
        ((problem_position + 1) % 3) + 1),
      (new_case_id, 'action',
        'Apply a display filter and accept the original recording without checking the acquisition setup.',
        (action_position % 3) + 1),
      (new_case_id, 'action',
        'Increase display gain and accept the original recording without correcting the acquisition problem.',
        ((action_position + 1) % 3) + 1),
      (new_case_id, 'quality',
        'Accept the original recording because a corrective action has been selected.',
        (quality_position % 3) + 1),
      (new_case_id, 'quality',
        'Confirm a cardiac diagnosis using the acquisition artifact alone.',
        ((quality_position + 1) % 3) + 1);

    insert into private.case_answers (
      case_id, correct_problem_option_id, correct_action_option_id,
      correct_quality_option_id, explanation,
      problem_feedback, action_feedback, quality_feedback
    ) values (
      new_case_id, problem_id, action_id, quality_id,
      case_data.problem_feedback || ' ' || case_data.action_label,
      case_data.problem_feedback,
      'For this simulated scenario: ' || case_data.action_label,
      quality_explanation
    );
  end loop;
end;
$$;

commit;

select c.title, c.is_free, c.is_published, count(o.id) as total_options
from public.ecg_cases as c
join public.case_options as o on o.case_id = c.id
where c.package_id = 'ecg-extra-7'
group by c.id, c.title, c.is_free, c.is_published, c.display_order
order by c.display_order;
