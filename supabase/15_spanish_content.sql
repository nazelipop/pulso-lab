-- PulsoLab: traducción del contenido de Supabase al español.
-- No cambia identificadores, respuestas correctas, puntajes, accesos ni permisos.
-- Incluye traducción de las explicaciones del historial existente.
begin;

create temporary table pulsolab_es_cases (
  number integer primary key,
  description text not null,
  problem_feedback text not null,
  action_feedback text not null
) on commit drop;

insert into pulsolab_es_cases
select * from jsonb_to_recordset($cases_es$[{"number": 1, "description": "Un ECG sintético obtenido durante una práctica muestra un desplazamiento lento de la línea de base hacia arriba y hacia abajo. Revisa la calidad de adquisición.", "problem_feedback": "El desplazamiento lento de la línea de base representa variación de la línea de base en esta señal sintética. El ejercicio no establece un diagnóstico clínico.", "action_feedback": "Comprobar el contacto de los electrodos, reducir el movimiento y repetir el registro."}, {"number": 2, "description": "Un ECG sintético obtenido durante una práctica presenta una oscilación rápida y regular superpuesta a la señal. El escenario incluye equipos eléctricos cercanos.", "problem_feedback": "La oscilación regular representa interferencia de la red eléctrica en este modelo sintético. No se deben alterar las conexiones eléctricas de protección.", "action_feedback": "Comprobar el contacto de los electrodos y las fuentes cercanas de interferencia eléctrica según las instrucciones del equipo; después repetir el registro."}, {"number": 3, "description": "Un ECG sintético presenta ráfagas de ruido irregular de alta frecuencia mientras la persona simulada mantiene los brazos tensos.", "problem_feedback": "Las ráfagas asociadas a la tensión muscular representan artefacto muscular. Este caso trata de la calidad de adquisición, no del diagnóstico de una enfermedad cardíaca.", "action_feedback": "Pedir a la persona que se relaje, apoyar sus extremidades y repetir el registro."}, {"number": 4, "description": "Un ECG sintético muestra desplazamientos bruscos de la línea de base cuando se tira del cable del electrodo simulado. La conexión se mantiene, pero el movimiento modifica el contacto.", "problem_feedback": "El movimiento del cable produce alteraciones bruscas de la línea de base. En este escenario, el problema es un artefacto por movimiento del electrodo.", "action_feedback": "Estabilizar el electrodo y el cable, comprobar el contacto y repetir el registro."}, {"number": 5, "description": "Durante un registro simulado, el trazado queda plano después de tres segundos. El simulador también informa de un electrodo desconectado (LEAD OFF), porque se desconectó deliberadamente uno de ellos. Es un montaje de entrenamiento conocido, no un evento en un paciente real.", "problem_feedback": "La alerta del equipo y la desconexión simulada conocida identifican un fallo de adquisición. Una línea plana por sí sola no permite determinar la causa ni establecer un diagnóstico clínico.", "action_feedback": "Reconectar el electrodo simulado, verificar la conexión y obtener un nuevo registro."}, {"number": 6, "description": "El modelo de adquisición sintético limita la amplitud de la señal. Varios picos alcanzan exactamente el mismo límite superior y tienen la parte superior aplanada. El límite ocurre durante la adquisición, no solo en la pantalla.", "problem_feedback": "Los picos aplanados en el límite de adquisición representan recorte de la señal. Cambiar únicamente la visualización no recupera la información perdida durante la adquisición.", "action_feedback": "Comprobar el rango y la configuración de adquisición según las instrucciones del equipo y repetir el registro sin saturación."}, {"number": 7, "description": "Un ECG sintético contiene un desplazamiento lento de la línea de base de mayor amplitud que el ejemplo introductorio. El simulador lo relaciona con movimiento durante la adquisición.", "problem_feedback": "El cambio lento de la línea de base representa variación de la línea de base. Este caso modifica la amplitud y el ritmo del desplazamiento para ampliar la práctica.", "action_feedback": "Reducir el movimiento y comprobar el contacto de los electrodos antes de obtener un nuevo registro."}, {"number": 8, "description": "Un ECG sintético contiene oscilaciones rápidas y regulares principalmente en el intervalo central del registro. El simulador introduce interferencia eléctrica durante ese periodo.", "problem_feedback": "El modelo añade interferencia eléctrica periódica durante parte del trazado. Su aparición intermitente no constituye un diagnóstico cardíaco. No se deben alterar las conexiones eléctricas de protección.", "action_feedback": "Comprobar el contacto de los electrodos y la interferencia eléctrica cercana según las instrucciones del equipo; después repetir el registro."}, {"number": 9, "description": "Un ECG sintético contiene ruido irregular sostenido de alta frecuencia mientras la persona simulada mantiene los brazos tensos. El intervalo de ruido es más prolongado que en el ejercicio introductorio.", "problem_feedback": "El ruido sostenido representa actividad muscular durante la tensión. El escenario evalúa la calidad de adquisición; no diagnostica un trastorno del movimiento.", "action_feedback": "Pedir a la persona que se relaje, apoyar sus extremidades y repetir el registro."}, {"number": 10, "description": "Un ECG sintético combina un desplazamiento lento de la línea de base con ráfagas de ruido irregular de alta frecuencia. El simulador introduce movimiento y tensión muscular.", "problem_feedback": "El trazado combina variación de la línea de base y artefacto muscular. Varias alteraciones pueden coexistir; identificar una no explica necesariamente todo el problema simulado.", "action_feedback": "Reducir el movimiento, apoyar las extremidades relajadas, comprobar el contacto de los electrodos y repetir el registro."}]$cases_es$::jsonb)
as records(number integer, description text, problem_feedback text, action_feedback text);

create temporary table pulsolab_es_labels (
  en text primary key,
  es text not null
) on commit drop;

insert into pulsolab_es_labels
select key, value from jsonb_each_text($labels_es${"Baseline wander": "Variación de la línea de base", "Power-line interference": "Interferencia de la red eléctrica", "Muscle artifact": "Artefacto muscular", "Check electrode contact and reduce movement, then repeat the recording.": "Comprobar el contacto de los electrodos, reducir el movimiento y repetir el registro.", "Check electrode contact and nearby sources of electrical interference according to equipment instructions, then repeat the recording.": "Comprobar el contacto de los electrodos y las fuentes cercanas de interferencia eléctrica según las instrucciones del equipo; después repetir el registro.", "Ask the subject to relax and support their limbs, then repeat the recording.": "Pedir a la persona que se relaje, apoyar sus extremidades y repetir el registro.", "Accept the original recording without checking signal quality.": "Aceptar el registro original sin comprobar la calidad de la señal.", "Repeat the recording after correcting the acquisition problem, then check that the new signal has adequate quality.": "Repetir el registro después de corregir el problema de adquisición y comprobar que la nueva señal tenga calidad adecuada.", "Confirm a cardiac diagnosis using the artifact alone.": "Confirmar un diagnóstico cardíaco utilizando únicamente el artefacto.", "Electrode motion artifact": "Artefacto por movimiento del electrodo", "Stabilize the electrode and cable, check contact, and repeat the recording.": "Estabilizar el electrodo y el cable, comprobar el contacto y repetir el registro.", "Signal clipping": "Recorte de la señal", "Electrode disconnection in the simulated setup": "Desconexión de un electrodo en el montaje simulado", "Reconnect the simulated electrode, verify the connection, and acquire a new recording.": "Reconectar el electrodo simulado, verificar la conexión y obtener un nuevo registro.", "Signal clipping during acquisition": "Recorte de la señal durante la adquisición", "Check the acquisition range and settings according to equipment instructions, then repeat the recording without saturation.": "Comprobar el rango y la configuración de adquisición según las instrucciones del equipo y repetir el registro sin saturación.", "Electrode disconnection": "Desconexión de un electrodo", "Reduce movement and check electrode contact before acquiring a new recording.": "Reducir el movimiento y comprobar el contacto de los electrodos antes de obtener un nuevo registro.", "Intermittent power-line interference": "Interferencia intermitente de la red eléctrica", "Check electrode contact and nearby electrical interference according to equipment instructions, then repeat the recording.": "Comprobar el contacto de los electrodos y la interferencia eléctrica cercana según las instrucciones del equipo; después repetir el registro.", "Sustained muscle artifact": "Artefacto muscular sostenido", "Baseline wander only": "Únicamente variación de la línea de base", "Combined baseline wander and muscle artifact": "Variación de la línea de base combinada con artefacto muscular", "Reduce movement, support relaxed limbs, check electrode contact, and repeat the recording.": "Reducir el movimiento, apoyar las extremidades relajadas, comprobar el contacto de los electrodos y repetir el registro.", "Power-line interference only": "Únicamente interferencia de la red eléctrica", "Signal clipping only": "Únicamente recorte de la señal", "Repeat the recording after correcting the acquisition problem, then check the quality of the new signal.": "Repetir el registro después de corregir el problema de adquisición y comprobar la calidad de la nueva señal.", "Apply a display filter and accept the original recording without checking the acquisition setup.": "Aplicar un filtro de visualización y aceptar el registro original sin revisar el montaje de adquisición.", "Increase display gain and accept the original recording without correcting the acquisition problem.": "Aumentar la ganancia de visualización y aceptar el registro original sin corregir el problema de adquisición.", "Accept the original recording because a corrective action has been selected.": "Aceptar el registro original porque se ha seleccionado una acción correctiva.", "Confirm a cardiac diagnosis using the acquisition artifact alone.": "Confirmar un diagnóstico cardíaco utilizando únicamente el artefacto de adquisición."}$labels_es$::jsonb);

-- Verificar que los diez casos coinciden con la estructura preparada.
do $$
declare
  n integer;
begin
  for n in 1..10 loop
    if (select count(*) from public.ecg_cases c
        where c.display_order = n
          and ((n <= 3 and c.is_free = true and c.package_id is null)
            or (n >= 4 and c.is_free = false and c.package_id = 'ecg-extra-7'))
    ) <> 1 then
      raise exception 'No se encontró exactamente un caso para el número %.', n;
    end if;
  end loop;

  if exists (
    select 1 from public.ecg_cases c
    join pulsolab_es_cases t on t.number = c.display_order
    where (c.is_free = true and c.package_id is null)
       or c.package_id = 'ecg-extra-7'
    group by c.id
    having (select count(*) from public.case_options o where o.case_id = c.id) <> 9
  ) then
    raise exception 'Se esperaban nueve opciones por caso. No se aplicó la traducción.';
  end if;

  if exists (
    select 1 from public.case_options o
    join public.ecg_cases c on c.id = o.case_id
    join pulsolab_es_cases t on t.number = c.display_order
    where ((c.is_free = true and c.package_id is null)
        or c.package_id = 'ecg-extra-7')
      and not exists (
        select 1 from pulsolab_es_labels l
        where l.en = o.label or l.es = o.label
      )
  ) then
    raise exception 'Hay opciones con textos distintos de los previstos. Comparte este error antes de continuar.';
  end if;
end;
$$;

update public.ecg_cases c
set title = 'Caso ' || lpad(t.number::text, 2, '0'),
    description = t.description,
    problem_question = '¿Qué problema de adquisición explica mejor esta señal y el escenario?',
    action_question = '¿Qué acción correctiva es la más adecuada para este escenario?',
    quality_question = '¿Qué debes hacer antes de aceptar este registro para su interpretación?'
from pulsolab_es_cases t
where c.display_order = t.number
  and ((c.is_free = true and c.package_id is null)
    or c.package_id = 'ecg-extra-7');

update public.case_options o
set label = l.es
from pulsolab_es_labels l, public.ecg_cases c, pulsolab_es_cases t
where o.label = l.en and o.case_id = c.id and c.display_order = t.number
  and ((c.is_free = true and c.package_id is null)
    or c.package_id = 'ecg-extra-7');

update private.case_answers a
set problem_feedback = t.problem_feedback,
    action_feedback = t.action_feedback,
    quality_feedback = $quality_es$Corregir el montaje no repara el registro original. Después de corregir el problema, repite la adquisición y comprueba la calidad de la nueva señal. Este ejercicio no certifica la aptitud de un registro para uso clínico.$quality_es$,
    explanation = t.problem_feedback || ' ' || t.action_feedback
from public.ecg_cases c, pulsolab_es_cases t
where a.case_id = c.id and c.display_order = t.number
  and ((c.is_free = true and c.package_id is null)
    or c.package_id = 'ecg-extra-7');

update public.case_packages
set title = 'Paquete de práctica de ECG',
    description = 'Siete casos adicionales de ECG sintético con preguntas guiadas y explicaciones educativas.'
where id = 'ecg-extra-7';

-- Traducir explicaciones antiguas conservando las respuestas y el puntaje guardados.
update public.attempts h
set feedback =
  'Identificación del problema: '
  || (case when h.problem_option_id = a.correct_problem_option_id
      then 'correcto. ' else 'incorrecto. ' end)
  || a.problem_feedback
  || ' Acción correctiva: '
  || (case when h.action_option_id = a.correct_action_option_id
      then 'correcto. ' else 'incorrecto. ' end)
  || a.action_feedback
  || (case when h.max_score = 3 and h.quality_option_id is not null then
       ' Comprobación de calidad: '
       || (case when h.quality_option_id = a.correct_quality_option_id
           then 'correcto. ' else 'incorrecto. ' end)
       || a.quality_feedback
     else '' end)
from private.case_answers a, public.ecg_cases c, pulsolab_es_cases t
where h.case_id = a.case_id and c.id = a.case_id
  and c.display_order = t.number
  and ((c.is_free = true and c.package_id is null)
    or c.package_id = 'ecg-extra-7');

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
    raise exception 'Inicia sesión antes de comprobar una respuesta.';
  end if;

  if not public.can_access_ecg_case(p_case_id) then
    raise exception 'Este caso no está disponible para esta cuenta.';
  end if;

  if p_question_type is null
    or p_question_type not in ('problem', 'action', 'quality') then
    raise exception 'Tipo de pregunta no válido.';
  end if;

  if not exists (
    select 1 from public.case_options
    where id = p_option_id and case_id = p_case_id
      and question_type = p_question_type
  ) then
    raise exception 'Selecciona una opción válida para esta pregunta.';
  end if;

  select * into answer_key from private.case_answers
  where case_id = p_case_id;
  if not found then
    raise exception 'La explicación de este caso no está disponible.';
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
    raise exception 'La configuración de las explicaciones está incompleta.';
  end if;

  return jsonb_build_object(
    'question_type', p_question_type,
    'is_correct', p_option_id = correct_option_id,
    'correct_answer', correct_label,
    'feedback', explanation
  );
end;
$$;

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
    raise exception 'Inicia sesión antes de enviar tus respuestas.';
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
    'Identificación del problema: '
    || (case when problem_correct then 'correcto. ' else 'incorrecto. ' end)
    || (problem_result->>'feedback')
    || ' Acción correctiva: '
    || (case when action_correct then 'correcto. ' else 'incorrecto. ' end)
    || (action_result->>'feedback')
    || ' Comprobación de calidad: '
    || (case when quality_correct then 'correcto. ' else 'incorrecto. ' end)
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
    raise exception 'Inicia sesión para utilizar la simulación.';
  end if;

  if p_action is null or p_action not in (
    'start', 'status', 'reconnect', 'stabilize', 'relax', 'repeat', 'accept'
  ) then
    raise exception 'Acción de simulación no válida.';
  end if;

  if p_action = 'start' then
    if p_session_id is not null then
      raise exception 'Inicia una simulación nueva sin identificador de sesión.';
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
          'Simulación iniciada. Hay un electrodo desconectado. No se puede aceptar el registro original.'
        when 'movement' then
          'Simulación iniciada. El movimiento del cable y de la persona altera el registro. Los electrodos permanecen conectados.'
        when 'muscle_tension' then
          'Simulación iniciada. Las extremidades tensas y sin apoyo añaden ruido muscular al registro. Los electrodos permanecen conectados.'
      end
    ) returning * into simulation;

  else
    select * into simulation
    from public.acquisition_sessions
    where id = p_session_id and user_id = current_user_id
    for update;

    if not found then
      raise exception 'No se encontró esta simulación para la cuenta actual.';
    end if;
  end if;

  case simulation.scenario
    when 'disconnected_electrode' then
      scenario_title := 'Electrodo desconectado';
      corrective_action := 'reconnect';
      correction_label := 'Reconectar electrodo';
    when 'movement' then
      scenario_title := 'Movimiento durante la adquisición';
      corrective_action := 'stabilize';
      correction_label := 'Estabilizar el cable y reducir el movimiento';
    when 'muscle_tension' then
      scenario_title := 'Tensión muscular';
      corrective_action := 'relax';
      correction_label := 'Relajar y apoyar las extremidades';
  end case;

  if p_action <> 'start' and not simulation.accepted then
    if p_action in ('reconnect', 'stabilize', 'relax') then
      if p_action <> corrective_action then
        simulation.last_message :=
          'Esta acción no resuelve el problema simulado actual. Acción necesaria: '
          || correction_label || '.';
      elsif simulation.setup_corrected then
        simulation.last_message :=
          'El problema del montaje simulado ya se corrigió.';
      else
        simulation.setup_corrected := true;
        simulation.electrode_connected := true;
        simulation.recorded_after_correction := false;
        simulation.quality_ok := false;
        simulation.last_validation := 'pending';
        simulation.last_message :=
          'Corrección simulada completada: ' || correction_label
          || '. Esto no repara el registro original. Repite la adquisición simulada.';
      end if;

    elsif p_action = 'repeat' then
      if not simulation.setup_corrected then
        simulation.last_message :=
          'El problema de adquisición simulado sigue presente. Primero: '
          || correction_label || '.';
      else
        -- A predefined simulator transition, not automatic ECG analysis.
        simulation.recorded_after_correction := true;
        simulation.quality_ok := true;
        simulation.last_validation := 'pending';
        simulation.last_message :=
          'La adquisición simulada se repitió después de la corrección. El simulador informa de calidad adecuada. Solicita la validación para finalizar.';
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
          'Aceptado para esta simulación. Se corrigió el problema, se repitió la adquisición y se superó la comprobación de calidad simulada. No es una certificación clínica.';
      else
        simulation.blocked_attempts := simulation.blocked_attempts + 1;
        simulation.last_validation := 'blocked';
        if not simulation.setup_corrected then
          simulation.last_message :=
            'Bloqueado: no se ha corregido el problema de adquisición. Primero: '
            || correction_label || '. Después repite la adquisición simulada.';
        elsif not simulation.electrode_connected then
          simulation.last_message :=
            'Bloqueado: hay un electrodo desconectado.';
        elsif not simulation.recorded_after_correction then
          simulation.last_message :=
            'Bloqueado: corregir el montaje no repara el registro original. Primero repite la adquisición simulada.';
        else
          simulation.last_message :=
            'Bloqueado: la calidad de la señal simulada es insuficiente.';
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

-- Mensajes visibles al consultar el paquete.
create or replace function public.get_package_status(p_package_id text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid;
  package_record public.case_packages%rowtype;
  access_record public.package_entitlements%rowtype;
  access_status text := 'locked';
begin
  current_user_id := auth.uid();
  if current_user_id is null then
    raise exception 'Inicia sesión para consultar este paquete.';
  end if;
  select * into package_record from public.case_packages
  where id = p_package_id and is_visible = true;
  if not found then
    raise exception 'El paquete no está disponible.';
  end if;
  select * into access_record from public.package_entitlements
  where user_id = current_user_id and package_id = p_package_id;
  if found then
    if access_record.revoked_at is not null then
      access_status := 'revoked';
    elsif access_record.access_type = 'demo' then
      if access_record.expires_at > now() then
        access_status := 'demo';
      else
        access_status := 'expired';
      end if;
    elsif access_record.access_type = 'verified_purchase'
      and access_record.verified_at is not null
      and access_record.payment_reference is not null then
      access_status := 'verified_purchase';
    end if;
  end if;
  return jsonb_build_object(
    'package_id', package_record.id,
    'title', package_record.title,
    'description', package_record.description,
    'case_count', package_record.case_count,
    'payments_enabled', package_record.payments_enabled,
    'access_status', access_status,
    'expires_at', access_record.expires_at
  );
end;
$$;

-- Traducir el mensaje actual de simulaciones ya guardadas.
-- No modifica su escenario, fechas, bloqueos ni estado de aceptación.
update public.acquisition_sessions
set last_message = case
  when accepted then
    'Aceptado para esta simulación. Se corrigió el problema, se repitió la adquisición y se superó la comprobación de calidad simulada. No es una certificación clínica.'
  when last_validation = 'blocked' and not setup_corrected then
    'Aceptación bloqueada: primero corrige el problema de adquisición y después repite el registro simulado.'
  when last_validation = 'blocked' and not recorded_after_correction then
    'Aceptación bloqueada: corregir el montaje no repara el registro original. Repite la adquisición simulada.'
  when last_validation = 'blocked' then
    'Aceptación bloqueada: revisa las condiciones y la calidad de la señal simulada.'
  when recorded_after_correction and quality_ok then
    'Adquisición simulada repetida. La calidad simulada es adecuada. Solicita la validación para finalizar.'
  when setup_corrected then
    'Corrección simulada completada. Repite la adquisición antes de solicitar la aceptación.'
  else
    'Simulación iniciada. Revisa y corrige el problema de adquisición antes de aceptar el registro.'
end;

alter table public.acquisition_sessions
alter column last_message set default
'Simulación iniciada. Hay un electrodo desconectado.';

-- CREATE OR REPLACE conserva los permisos; restringirlos explícitamente.
revoke all privileges on function public.check_ecg_answer(uuid, text, uuid)
from public, anon, authenticated;
grant execute on function public.check_ecg_answer(uuid, text, uuid) to authenticated;
revoke all privileges on function public.submit_ecg_attempt(uuid, uuid, uuid, uuid)
from public, anon, authenticated;
grant execute on function public.submit_ecg_attempt(uuid, uuid, uuid, uuid) to authenticated;
revoke all privileges on function public.run_acquisition_action(text, uuid)
from public, anon, authenticated;
grant execute on function public.run_acquisition_action(text, uuid) to authenticated;
revoke all privileges on function public.get_package_status(text)
from public, anon, authenticated;
grant execute on function public.get_package_status(text) to authenticated;

notify pgrst, 'reload schema';
commit;

select title, description, problem_question
from public.ecg_cases
where (is_free = true and package_id is null) or package_id = 'ecg-extra-7'
order by display_order;
