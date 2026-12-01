-- PulsoLab: three predefined acquisition-quality training scenarios.
-- Preserves existing sessions. No ECG image analysis is performed.
begin;

alter table public.acquisition_sessions
add column scenario text not null default 'disconnected_electrode'
check (scenario in ('disconnected_electrode', 'movement', 'muscle_tension'));

alter table public.acquisition_sessions
add column setup_corrected boolean not null default false;

-- Existing sessions all belonged to the disconnected-electrode scenario.
update public.acquisition_sessions
set setup_corrected = electrode_connected;

alter table public.acquisition_sessions
add constraint accepted_requires_corrected_setup
check (
  not accepted or (
    setup_corrected and electrode_connected
    and recorded_after_correction and quality_ok
  )
);

-- Same parameters as the existing function: no duplicate RPC is created.
create or replace function public.run_acquisition_action(
  p_action text,
  p_session_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid;
  simulation public.acquisition_sessions%rowtype;
  previous_scenario text;
  next_scenario text;
  scenario_title text;
  corrective_action text;
  correction_label text;
begin
  current_user_id := auth.uid();

  if current_user_id is null then
    raise exception 'Please sign in to use the simulation.';
  end if;

  if p_action is null or p_action not in (
    'start', 'status', 'reconnect', 'stabilize', 'relax', 'repeat', 'accept'
  ) then
    raise exception 'Invalid simulation action.';
  end if;

  if p_action = 'start' then
    if p_session_id is not null then
      raise exception 'Start a new simulation without a session ID.';
    end if;

    select s.scenario into previous_scenario
    from public.acquisition_sessions as s
    where s.user_id = current_user_id
    order by s.created_at desc, s.id desc
    limit 1;

    select candidate.scenario into next_scenario
    from unnest(array[
      'disconnected_electrode', 'movement', 'muscle_tension'
    ]::text[]) as candidate(scenario)
    where candidate.scenario is distinct from previous_scenario
    order by random()
    limit 1;

    insert into public.acquisition_sessions (
      user_id, scenario, electrode_connected, setup_corrected, last_message
    ) values (
      current_user_id,
      next_scenario,
      next_scenario <> 'disconnected_electrode',
      false,
      case next_scenario
        when 'disconnected_electrode' then
          'Simulation started. An electrode is disconnected. The original recording cannot be accepted.'
        when 'movement' then
          'Simulation started. Cable and subject movement disturb the recording. The electrodes remain connected.'
        when 'muscle_tension' then
          'Simulation started. Tense unsupported limbs add muscle noise to the recording. The electrodes remain connected.'
      end
    ) returning * into simulation;

  else
    select * into simulation
    from public.acquisition_sessions
    where id = p_session_id and user_id = current_user_id
    for update;

    if not found then
      raise exception 'Simulation not found for this account.';
    end if;
  end if;

  case simulation.scenario
    when 'disconnected_electrode' then
      scenario_title := 'Disconnected electrode';
      corrective_action := 'reconnect';
      correction_label := 'Reconnect electrode';
    when 'movement' then
      scenario_title := 'Movement during acquisition';
      corrective_action := 'stabilize';
      correction_label := 'Stabilize cable and reduce movement';
    when 'muscle_tension' then
      scenario_title := 'Muscle tension';
      corrective_action := 'relax';
      correction_label := 'Relax and support limbs';
  end case;

  if p_action <> 'start' and not simulation.accepted then
    if p_action in ('reconnect', 'stabilize', 'relax') then
      if p_action <> corrective_action then
        simulation.last_message :=
          'This action does not resolve the current simulated problem. Required action: '
          || correction_label || '.';
      elsif simulation.setup_corrected then
        simulation.last_message :=
          'The simulated setup has already been corrected.';
      else
        simulation.setup_corrected := true;
        simulation.electrode_connected := true;
        simulation.recorded_after_correction := false;
        simulation.quality_ok := false;
        simulation.last_validation := 'pending';
        simulation.last_message :=
          'Simulated correction completed: ' || correction_label
          || '. This does not repair the original recording. Repeat the simulated acquisition.';
      end if;

    elsif p_action = 'repeat' then
      if not simulation.setup_corrected then
        simulation.last_message :=
          'The simulated acquisition problem is still present. First: '
          || correction_label || '.';
      else
        -- A predefined simulator transition, not automatic ECG analysis.
        simulation.recorded_after_correction := true;
        simulation.quality_ok := true;
        simulation.last_validation := 'pending';
        simulation.last_message :=
          'Simulated acquisition repeated after correction. The simulator now reports adequate quality. Request validation to finish.';
      end if;

    elsif p_action = 'accept' then
      if simulation.setup_corrected
        and simulation.electrode_connected
        and simulation.recorded_after_correction
        and simulation.quality_ok then
        simulation.accepted := true;
        simulation.accepted_at := now();
        simulation.last_validation := 'accepted';
        simulation.last_message :=
          'Accepted for this simulation. The acquisition problem was corrected, acquisition was repeated, and the simulated quality check passed. This is not clinical certification.';
      else
        simulation.blocked_attempts := simulation.blocked_attempts + 1;
        simulation.last_validation := 'blocked';
        if not simulation.setup_corrected then
          simulation.last_message :=
            'Blocked: the acquisition problem has not been corrected. First: '
            || correction_label || '. Then repeat the simulated acquisition.';
        elsif not simulation.electrode_connected then
          simulation.last_message :=
            'Blocked: an electrode is disconnected.';
        elsif not simulation.recorded_after_correction then
          simulation.last_message :=
            'Blocked: correcting the setup does not repair the original recording. Repeat the simulated acquisition first.';
        else
          simulation.last_message :=
            'Blocked: simulated signal quality is inadequate.';
        end if;
      end if;
    end if;

    update public.acquisition_sessions
    set setup_corrected = simulation.setup_corrected,
        electrode_connected = simulation.electrode_connected,
        recorded_after_correction = simulation.recorded_after_correction,
        quality_ok = simulation.quality_ok,
        accepted = simulation.accepted,
        blocked_attempts = simulation.blocked_attempts,
        last_validation = simulation.last_validation,
        last_message = simulation.last_message,
        accepted_at = simulation.accepted_at
    where id = simulation.id and user_id = current_user_id;
  end if;

  return jsonb_build_object(
    'session_id', simulation.id,
    'scenario', simulation.scenario,
    'scenario_title', scenario_title,
    'corrective_action', corrective_action,
    'correction_label', correction_label,
    'setup_corrected', simulation.setup_corrected,
    'electrode_connected', simulation.electrode_connected,
    'recorded_after_correction', simulation.recorded_after_correction,
    'quality_ok', simulation.quality_ok,
    'accepted', simulation.accepted,
    'blocked_attempts', simulation.blocked_attempts,
    'validation_status', simulation.last_validation,
    'message', simulation.last_message
  );
end;
$$;

revoke all privileges on function public.run_acquisition_action(text, uuid)
from public, anon, authenticated;
grant execute on function public.run_acquisition_action(text, uuid)
to authenticated;

notify pgrst, 'reload schema';
commit;

select column_name, data_type
from information_schema.columns
where table_schema = 'public'
  and table_name = 'acquisition_sessions'
  and column_name in ('scenario', 'setup_corrected')
order by column_name;
