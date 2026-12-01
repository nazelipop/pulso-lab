-- PulsoLab: acceso gratuito a todos los casos publicados.
-- Conserva cuentas, intentos, respuestas y las políticas de privacidad.
begin;

-- No publica borradores ni cambia las imágenes o las respuestas.
update public.ecg_cases
set is_free = true,
    package_id = null
where is_free is distinct from true
   or package_id is not null;

-- Las políticas de casos, opciones e imágenes y las funciones de evaluación
-- existentes consultan esta misma regla de acceso.
create or replace function public.can_access_ecg_case(p_case_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1 from public.ecg_cases as c
    where c.id = p_case_id and c.is_published = true
  );
$$;

revoke all privileges on function public.can_access_ecg_case(uuid)
from public, anon, authenticated;
grant execute on function public.can_access_ecg_case(uuid) to authenticated;

notify pgrst, 'reload schema';
commit;

-- Los diez casos existentes deben mostrar is_free = true.
select title, is_free, is_published
from public.ecg_cases
order by display_order;
