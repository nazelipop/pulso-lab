begin;

do $$
declare
  test_user_id uuid;
  updated_rows integer;
begin
  select id
  into test_user_id
  from auth.users
  where lower(email) = lower('demo@example.com');

  if not found then
    raise exception 'Account not found. Check the email address.';
  end if;

  update public.package_entitlements
  set
    granted_at = now(),
    expires_at = now() + interval '7 days'
  where user_id = test_user_id
    and package_id = 'ecg-extra-7'
    and access_type = 'demo'
    and revoked_at is null;

  get diagnostics updated_rows = row_count;

  if updated_rows <> 1 then
    raise exception
      'No eligible demo found. Review the account access record.';
  end if;
end;
$$;

commit;
