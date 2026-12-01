begin;

do $$
declare
  test_user_id uuid;
begin
  select id
  into test_user_id
  from auth.users
  where lower(email) = lower('demo@example.com');

  if not found then
    raise exception 'Account not found. Check the email address.';
  end if;

  if exists (
    select 1
    from public.package_entitlements
    where user_id = test_user_id
      and package_id = 'ecg-extra-7'
  ) then
    raise exception
      'This account already has an access record. Review it before making changes.';
  end if;

  insert into public.package_entitlements (
    user_id,
    package_id,
    access_type,
    granted_at,
    expires_at
  )
  values (
    test_user_id,
    'ecg-extra-7',
    'demo',
    now(),
    now() + interval '7 days'
  );
end;
$$;

commit;

select package_id, access_type, granted_at, expires_at
from public.package_entitlements
where user_id = (
  select id
  from auth.users
  where lower(email) = lower('demo@example.com')
)
and package_id = 'ecg-extra-7';
