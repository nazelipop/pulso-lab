begin;

create function public.get_package_status(
  p_package_id text
)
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
    raise exception 'Please sign in to view this package.';
  end if;

  select *
  into package_record
  from public.case_packages
  where id = p_package_id
    and is_visible = true;

  if not found then
    raise exception 'Package not available.';
  end if;

  select *
  into access_record
  from public.package_entitlements
  where user_id = current_user_id
    and package_id = p_package_id;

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
      and access_record.payment_reference is not null
    then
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

revoke all privileges on function public.get_package_status(text)
from public, anon, authenticated;

grant execute on function public.get_package_status(text)
to authenticated;

commit;