-- Harbourview import staging RLS hardening
-- Role model: public.user_roles values admin/operator/analyst/viewer.
-- Raw import data remains private/admin gated. No anon access.

create or replace function harbourview_import.current_user_has_import_role(allowed_roles text[])
returns boolean
language sql
stable
security definer
set search_path = public, harbourview_import, pg_temp
as $$
  select exists (
    select 1
    from public.user_roles ur
    where ur.user_id = auth.uid()
      and ur.role = any(allowed_roles)
  );
$$;

revoke all on function harbourview_import.current_user_has_import_role(text[]) from public;
grant execute on function harbourview_import.current_user_has_import_role(text[]) to authenticated;
grant execute on function harbourview_import.current_user_has_import_role(text[]) to service_role;

revoke all on schema harbourview_import from public;
revoke all on schema harbourview_import from anon;
revoke all on all tables in schema harbourview_import from public;
revoke all on all tables in schema harbourview_import from anon;
revoke all on all sequences in schema harbourview_import from public;
revoke all on all sequences in schema harbourview_import from anon;

grant usage on schema harbourview_import to authenticated;
grant usage on schema harbourview_import to service_role;
grant select, insert, update, delete on all tables in schema harbourview_import to authenticated;
grant select, insert, update, delete on all tables in schema harbourview_import to service_role;
grant usage, select on all sequences in schema harbourview_import to authenticated;
grant usage, select on all sequences in schema harbourview_import to service_role;

alter default privileges in schema harbourview_import revoke all on tables from public;
alter default privileges in schema harbourview_import revoke all on tables from anon;
alter default privileges in schema harbourview_import grant select, insert, update, delete on tables to authenticated;
alter default privileges in schema harbourview_import grant select, insert, update, delete on tables to service_role;

alter table harbourview_import.stg_source_registry enable row level security;
alter table harbourview_import.stg_file_aliases enable row level security;
alter table harbourview_import.stg_companies enable row level security;
alter table harbourview_import.stg_contacts enable row level security;
alter table harbourview_import.stg_jurisdictions enable row level security;
alter table harbourview_import.stg_regulatory_events enable row level security;
alter table harbourview_import.stg_gatekeepers enable row level security;
alter table harbourview_import.stg_licensed_operators enable row level security;
alter table harbourview_import.stg_marketplace_suppliers enable row level security;
alter table harbourview_import.stg_evidence_sources enable row level security;
alter table harbourview_import.stg_analyst_notes enable row level security;

alter table harbourview_import.stg_source_registry force row level security;
alter table harbourview_import.stg_file_aliases force row level security;
alter table harbourview_import.stg_companies force row level security;
alter table harbourview_import.stg_contacts force row level security;
alter table harbourview_import.stg_jurisdictions force row level security;
alter table harbourview_import.stg_regulatory_events force row level security;
alter table harbourview_import.stg_gatekeepers force row level security;
alter table harbourview_import.stg_licensed_operators force row level security;
alter table harbourview_import.stg_marketplace_suppliers force row level security;
alter table harbourview_import.stg_evidence_sources force row level security;
alter table harbourview_import.stg_analyst_notes force row level security;

-- Control-layer tables: internal viewers may read registry metadata; only admin/operator may mutate.
drop policy if exists stg_source_registry_select_roles on harbourview_import.stg_source_registry;
create policy stg_source_registry_select_roles
  on harbourview_import.stg_source_registry
  for select
  to authenticated
  using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst','viewer']));

drop policy if exists stg_file_aliases_select_roles on harbourview_import.stg_file_aliases;
create policy stg_file_aliases_select_roles
  on harbourview_import.stg_file_aliases
  for select
  to authenticated
  using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst','viewer']));

-- Domain staging tables: analyst can review privately; viewer cannot access raw domain staging rows.
drop policy if exists stg_companies_select_roles on harbourview_import.stg_companies;
create policy stg_companies_select_roles on harbourview_import.stg_companies for select to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst']));

drop policy if exists stg_contacts_select_roles on harbourview_import.stg_contacts;
create policy stg_contacts_select_roles on harbourview_import.stg_contacts for select to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst']));

drop policy if exists stg_jurisdictions_select_roles on harbourview_import.stg_jurisdictions;
create policy stg_jurisdictions_select_roles on harbourview_import.stg_jurisdictions for select to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst']));

drop policy if exists stg_regulatory_events_select_roles on harbourview_import.stg_regulatory_events;
create policy stg_regulatory_events_select_roles on harbourview_import.stg_regulatory_events for select to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst']));

drop policy if exists stg_gatekeepers_select_roles on harbourview_import.stg_gatekeepers;
create policy stg_gatekeepers_select_roles on harbourview_import.stg_gatekeepers for select to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst']));

drop policy if exists stg_licensed_operators_select_roles on harbourview_import.stg_licensed_operators;
create policy stg_licensed_operators_select_roles on harbourview_import.stg_licensed_operators for select to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst']));

drop policy if exists stg_marketplace_suppliers_select_roles on harbourview_import.stg_marketplace_suppliers;
create policy stg_marketplace_suppliers_select_roles on harbourview_import.stg_marketplace_suppliers for select to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst']));

drop policy if exists stg_evidence_sources_select_roles on harbourview_import.stg_evidence_sources;
create policy stg_evidence_sources_select_roles on harbourview_import.stg_evidence_sources for select to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst']));

drop policy if exists stg_analyst_notes_select_roles on harbourview_import.stg_analyst_notes;
create policy stg_analyst_notes_select_roles on harbourview_import.stg_analyst_notes for select to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator','analyst']));

-- Mutations are admin/operator only across all staging tables.
drop policy if exists stg_source_registry_mutate_roles on harbourview_import.stg_source_registry;
create policy stg_source_registry_mutate_roles on harbourview_import.stg_source_registry for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));

drop policy if exists stg_file_aliases_mutate_roles on harbourview_import.stg_file_aliases;
create policy stg_file_aliases_mutate_roles on harbourview_import.stg_file_aliases for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));

drop policy if exists stg_companies_mutate_roles on harbourview_import.stg_companies;
create policy stg_companies_mutate_roles on harbourview_import.stg_companies for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));

drop policy if exists stg_contacts_mutate_roles on harbourview_import.stg_contacts;
create policy stg_contacts_mutate_roles on harbourview_import.stg_contacts for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));

drop policy if exists stg_jurisdictions_mutate_roles on harbourview_import.stg_jurisdictions;
create policy stg_jurisdictions_mutate_roles on harbourview_import.stg_jurisdictions for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));

drop policy if exists stg_regulatory_events_mutate_roles on harbourview_import.stg_regulatory_events;
create policy stg_regulatory_events_mutate_roles on harbourview_import.stg_regulatory_events for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));

drop policy if exists stg_gatekeepers_mutate_roles on harbourview_import.stg_gatekeepers;
create policy stg_gatekeepers_mutate_roles on harbourview_import.stg_gatekeepers for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));

drop policy if exists stg_licensed_operators_mutate_roles on harbourview_import.stg_licensed_operators;
create policy stg_licensed_operators_mutate_roles on harbourview_import.stg_licensed_operators for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));

drop policy if exists stg_marketplace_suppliers_mutate_roles on harbourview_import.stg_marketplace_suppliers;
create policy stg_marketplace_suppliers_mutate_roles on harbourview_import.stg_marketplace_suppliers for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));

drop policy if exists stg_evidence_sources_mutate_roles on harbourview_import.stg_evidence_sources;
create policy stg_evidence_sources_mutate_roles on harbourview_import.stg_evidence_sources for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));

drop policy if exists stg_analyst_notes_mutate_roles on harbourview_import.stg_analyst_notes;
create policy stg_analyst_notes_mutate_roles on harbourview_import.stg_analyst_notes for all to authenticated using (harbourview_import.current_user_has_import_role(array['admin','operator'])) with check (harbourview_import.current_user_has_import_role(array['admin','operator']));
