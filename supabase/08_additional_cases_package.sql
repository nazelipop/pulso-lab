begin;

-- Catálogo de paquetes.
create table public.case_packages (
  id text primary key,
  title text not null,
  description text not null,
  case_count integer not null check (case_count > 0),
  is_visible boolean not null default true,
  payments_enabled boolean not null default false,
  created_at timestamptz not null default now()
);

insert into public.case_packages (
  id,
  title,
  description,
  case_count,
  payments_enabled
)
values (
  'ecg-extra-7',
  'ECG Practice Pack',
  'Seven additional synthetic ECG cases with '
  'guided questions and educational feedback.',
  7,
  false
);

-- Accesos asociados a la cuenta del usuario.
create table public.package_entitlements (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  package_id text not null references public.case_packages(id),

  access_type text not null
    check (access_type in ('demo', 'verified_purchase')),

  granted_at timestamptz not null default now(),
  expires_at timestamptz,
  revoked_at timestamptz,

  payment_reference text,
  verified_at timestamptz,

  unique (user_id, package_id),

  constraint entitlement_evidence_check
  check (
    (
      access_type = 'demo'
      and expires_at is not null
      and payment_reference is null
      and verified_at is null
    )
    or
    (
      access_type = 'verified_purchase'
      and expires_at is null
      and payment_reference is not null
      and length(trim(payment_reference)) > 0
      and verified_at is not null
    )
  ),

  constraint entitlement_expiry_check
  check (
    expires_at is null
    or expires_at > granted_at
  )
);

-- Relacionar los futuros casos adicionales con su paquete.
alter table public.ecg_cases
add column package_id text
references public.case_packages(id);

alter table public.ecg_cases
add constraint ecg_cases_package_check
check (
  (is_free = true and package_id is null)
  or
  (is_free = false and package_id is not null)
);

alter table public.case_packages enable row level security;
alter table public.package_entitlements enable row level security;

revoke all privileges
on table public.case_packages, public.package_entitlements
from public, anon, authenticated;

grant select
on table public.case_packages, public.package_entitlements
to authenticated;

create policy "Read visible packages"
on public.case_packages
for select
to authenticated
using (is_visible = true);

create policy "Read own package entitlements"
on public.package_entitlements
for select
to authenticated
using ((select auth.uid()) = user_id);

commit;

-- Comprobar el paquete.
select id, title, case_count, payments_enabled
from public.case_packages;