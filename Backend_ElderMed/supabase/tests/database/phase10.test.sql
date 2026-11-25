begin;
create extension if not exists pgtap with schema extensions;
set local search_path=public,extensions,pg_temp;
select plan(6);
select ok(not has_table_privilege('eldermed_auth_api','public.audit_logs','UPDATE'),
    'Backend role cannot rewrite audit rows');
select ok(not has_table_privilege('eldermed_auth_api','public.audit_logs','DELETE'),
    'Backend role cannot erase audit rows');
select ok(not has_function_privilege('authenticated',
    'eldermed_private.admin_identity(text)','EXECUTE'), 'Identity lookup is server-only');
select ok(not has_table_privilege('eldermed_auth_api','auth.users','SELECT'),
    'Backend role has no direct access to the Auth user table');
select ok(not has_column_privilege('eldermed_auth_api','public.audit_logs','actor_role','INSERT'),
    'Caller cannot supply the historical actor role');
select ok(not has_column_privilege('eldermed_auth_api','public.profiles','consent_accepted_at','UPDATE'),
    'Backend role cannot edit stored personal consent directly');
select * from finish();
rollback;
