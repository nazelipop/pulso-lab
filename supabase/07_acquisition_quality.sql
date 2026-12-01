begin;

-- Estado de cada simulación de calidad de adquisición.
create table public.acquisition_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  electrode_connected boolean not null default false,
  recorded_after_correction boolean not null default false,
  quality_ok boolean not null default false,
  accepted boolean not null default false,
  blocked_attempts integer not null default 0
    check (blocked_attempts >= 0),
  last_validation text not null default 'pending'
    check (last_validation in ('pending', 'blocked', 'accepted')),
  last_message text not null default
    'Simulation started. An electrode is disconnected.',
  created_at timestamptz not null default now(),
  accepted_at timestamptz,

  constraint accepted_requires_quality
  check (
    not accepted
    or (
      electrode_connected
      and recorded_after_correction
      and quality_ok
    )
  ),

  constraint acceptance_timestamp
  check (
    (accepted and accepted_at is not null)
    or (not accepted and accepted_at is null)
  )
);

create index acquisition_sessions_user_idx
on public.acquisition_sessions(user_id, created_at desc);

alter table public.acquisition_sessions
enable row level security;

revoke all privileges on table public.acquisition_sessions
from public, anon, authenticated;

grant select on table public.acquisition_sessions
to authenticated;

create policy "Read own acquisition simulations"
on public.acquisition_sessions
for select
to authenticated
using ((select auth.uid()) = user_id);

-- La aplicación envía acciones, no estados de calidad.
create function public.run_acquisition_action(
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
begin
  current_user_id := auth.uid();

  if current_user_id is null then
    raise exception 'Please sign in to use the simulation.';
  end if;

  if p_action is null
    or p_action not in (
      'start',
      'status',
      'reconnect',
      'repeat',
      'accept'
    )
  then
    raise exception 'Invalid simulation action.';
  end if;

  if p_action = 'start' then
    if p_session_id is not null then
      raise exception 'Start a new simulation without a session ID.';
    end if;

    insert into public.acquisition_sessions(user_id)
    values (current_user_id)
    returning * into simulation;

  else
    -- Comprobar propiedad y bloquear la fila durante la operación.
    select *
    into simulation
    from public.acquisition_sessions
    where id = p_session_id
      and user_id = current_user_id
    for update;

    if not found then
      raise exception 'Simulation not found for this account.';
    end if;

    -- Una simulación aceptada queda finalizada.
    if not simulation.accepted then

      case p_action
        when 'status' then
          null;

        when 'reconnect' then
          if not simulation.electrode_connected then
            simulation.electrode_connected := true;
            simulation.recorded_after_correction := false;
            simulation.quality_ok := false;
            simulation.last_validation := 'pending';
            simulation.last_message :=
              'Electrode reconnected in the simulation. '
              'The original recording is still invalid. '
              'Repeat the simulated acquisition.';
          else
            simulation.last_message :=
              'The electrode is already connected.';
          end if;

        when 'repeat' then
          if not simulation.electrode_connected then
            simulation.last_message :=
              'Unable to obtain an adequate simulated recording. '
              'Reconnect the electrode first.';
          else
            -- Estado generado por el simulador:
            -- no representa un análisis de una imagen ECG.
            simulation.recorded_after_correction := true;
            simulation.quality_ok := true;
            simulation.last_validation := 'pending';
            simulation.last_message :=
              'Simulated acquisition repeated. '
              'The simulator now reports adequate signal quality. '
              'You may request validation.';
          end if;

        when 'accept' then
          if simulation.electrode_connected
            and simulation.recorded_after_correction
            and simulation.quality_ok
          then
            simulation.accepted := true;
            simulation.accepted_at := now();
            simulation.last_validation := 'accepted';
            simulation.last_message :=
              'Accepted for this simulation. '
              'The electrode is connected, acquisition was repeated, '
              'and the simulated quality check passed. '
              'This is not clinical certification.';
          else
            simulation.blocked_attempts :=
              simulation.blocked_attempts + 1;

            simulation.last_validation := 'blocked';

            if not simulation.electrode_connected then
              simulation.last_message :=
                'Blocked: an electrode is disconnected. '
                'Reconnect it and repeat the simulated acquisition.';
            elsif not simulation.recorded_after_correction then
              simulation.last_message :=
                'Blocked: reconnecting the electrode does not '
                'repair the original recording. '
                'Repeat the simulated acquisition first.';
            else
              simulation.last_message :=
                'Blocked: simulated signal quality is inadequate.';
            end if;
          end if;

        else
          raise exception 'Invalid simulation action.';
      end case;

      update public.acquisition_sessions
      set
        electrode_connected = simulation.electrode_connected,
        recorded_after_correction =
          simulation.recorded_after_correction,
        quality_ok = simulation.quality_ok,
        accepted = simulation.accepted,
        blocked_attempts = simulation.blocked_attempts,
        last_validation = simulation.last_validation,
        last_message = simulation.last_message,
        accepted_at = simulation.accepted_at
      where id = simulation.id
        and user_id = current_user_id;

    end if;
  end if;

  return jsonb_build_object(
    'session_id', simulation.id,
    'electrode_connected', simulation.electrode_connected,
    'recorded_after_correction',
      simulation.recorded_after_correction,
    'quality_ok', simulation.quality_ok,
    'accepted', simulation.accepted,
    'blocked_attempts', simulation.blocked_attempts,
    'validation_status', simulation.last_validation,
    'message', simulation.last_message
  );
end;
$$;

revoke all privileges on function public.run_acquisition_action(
  text, uuid
) from public, anon, authenticated;

grant execute on function public.run_acquisition_action(
  text, uuid
) to authenticated;

commit;

select routine_name, data_type
from information_schema.routines
where routine_schema = 'public'
  and routine_name = 'run_acquisition_action';