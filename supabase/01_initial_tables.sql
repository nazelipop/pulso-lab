begin;

-- Casos educativos. No contiene las respuestas correctas.
create table public.ecg_cases (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null,
  image_path text,
  problem_question text not null,
  action_question text not null,
  is_free boolean not null default true,
  is_published boolean not null default false,
  display_order integer not null default 0,
  created_at timestamptz not null default now()
);

-- Opciones disponibles para cada pregunta.
create table public.case_options (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.ecg_cases(id),
  question_type text not null
    check (question_type in ('problem', 'action')),
  label text not null,
  display_order integer not null default 0
);

-- Historial. Los resultados los escribirá el servidor.
create table public.attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  case_id uuid not null references public.ecg_cases(id),
  problem_option_id uuid not null references public.case_options(id),
  action_option_id uuid not null references public.case_options(id),
  score integer not null check (score between 0 and 2),
  feedback text not null,
  created_at timestamptz not null default now()
);

create index case_options_case_id_idx
  on public.case_options(case_id);

create index attempts_user_date_idx
  on public.attempts(user_id, created_at desc);

-- Activar la seguridad por fila en las tres tablas.
alter table public.ecg_cases enable row level security;
alter table public.case_options enable row level security;
alter table public.attempts enable row level security;

-- Quitar permisos generales a visitantes y usuarios de la app.
revoke all privileges
  on table public.ecg_cases, public.case_options, public.attempts
  from public, anon, authenticated;

-- Los usuarios con sesión podrán consultar,
-- sujetos a las reglas que definimos a continuación.
grant select
  on table public.ecg_cases, public.case_options, public.attempts
  to authenticated;

-- Solo se pueden consultar casos gratuitos publicados.
create policy "Read published free cases"
  on public.ecg_cases
  for select
  to authenticated
  using (is_free = true and is_published = true);

-- Solo se pueden consultar opciones de casos accesibles.
create policy "Read options for accessible cases"
  on public.case_options
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.ecg_cases
      where ecg_cases.id = case_options.case_id
        and ecg_cases.is_free = true
        and ecg_cases.is_published = true
    )
  );

-- Cada estudiante solo puede consultar su historial.
create policy "Read own attempts"
  on public.attempts
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

commit;