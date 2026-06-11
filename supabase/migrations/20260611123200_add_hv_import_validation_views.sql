-- Harbourview import staging validation views
-- Private validation helpers for control-load checks, RLS proof, and public-release HOLD gates.

create or replace view harbourview_import.v_hv_import_load_status as
select 'stg_source_registry'::text as table_name, count(*)::bigint as row_count from harbourview_import.stg_source_registry
union all select 'stg_file_aliases', count(*) from harbourview_import.stg_file_aliases
union all select 'stg_companies', count(*) from harbourview_import.stg_companies
union all select 'stg_contacts', count(*) from harbourview_import.stg_contacts
union all select 'stg_jurisdictions', count(*) from harbourview_import.stg_jurisdictions
union all select 'stg_regulatory_events', count(*) from harbourview_import.stg_regulatory_events
union all select 'stg_gatekeepers', count(*) from harbourview_import.stg_gatekeepers
union all select 'stg_licensed_operators', count(*) from harbourview_import.stg_licensed_operators
union all select 'stg_marketplace_suppliers', count(*) from harbourview_import.stg_marketplace_suppliers
union all select 'stg_evidence_sources', count(*) from harbourview_import.stg_evidence_sources
union all select 'stg_analyst_notes', count(*) from harbourview_import.stg_analyst_notes;

create or replace view harbourview_import.v_hv_import_decision_counts as
select import_decision_category, count(*)::bigint as source_file_count
from harbourview_import.stg_source_registry
group by import_decision_category;

create or replace view harbourview_import.v_hv_import_rls_status as
select
  n.nspname as schema_name,
  c.relname as table_name,
  c.relrowsecurity as rls_enabled,
  c.relforcerowsecurity as force_rls
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'harbourview_import'
  and c.relkind = 'r'
order by c.relname;

create or replace view harbourview_import.v_hv_import_role_access_matrix as
select * from (values
  ('admin','all staging tables','select/insert/update/delete','private staging operator'),
  ('operator','all staging tables','select/insert/update/delete','private staging operator'),
  ('analyst','source_registry, file_aliases, domain staging review tables','select only','private review support'),
  ('viewer','source_registry, file_aliases only','select only','metadata review only; no raw domain staging rows')
) as t(role_name, table_scope, allowed_action, boundary);

create or replace view harbourview_import.v_hv_import_domain_table_counts as
select * from harbourview_import.v_hv_import_load_status
where table_name not in ('stg_source_registry','stg_file_aliases');

create or replace view harbourview_import.v_hv_import_public_release_gate as
select
  case
    when exists (select 1 from harbourview_import.v_hv_import_domain_table_counts where row_count > 0)
      then 'HOLD: domain staging rows exist and require separate DTO/redaction release review'
    when (select row_count from harbourview_import.v_hv_import_load_status where table_name = 'stg_source_registry') = 468
     and (select row_count from harbourview_import.v_hv_import_load_status where table_name = 'stg_file_aliases') = 132
      then 'GO: control-layer load only; public domain release remains HOLD'
    else 'HOLD: expected control-layer row counts not proven'
  end as gate_status;

revoke all on harbourview_import.v_hv_import_load_status from public, anon;
revoke all on harbourview_import.v_hv_import_decision_counts from public, anon;
revoke all on harbourview_import.v_hv_import_rls_status from public, anon;
revoke all on harbourview_import.v_hv_import_role_access_matrix from public, anon;
revoke all on harbourview_import.v_hv_import_domain_table_counts from public, anon;
revoke all on harbourview_import.v_hv_import_public_release_gate from public, anon;

grant select on harbourview_import.v_hv_import_load_status to authenticated;
grant select on harbourview_import.v_hv_import_decision_counts to authenticated;
grant select on harbourview_import.v_hv_import_rls_status to authenticated;
grant select on harbourview_import.v_hv_import_role_access_matrix to authenticated;
grant select on harbourview_import.v_hv_import_domain_table_counts to authenticated;
grant select on harbourview_import.v_hv_import_public_release_gate to authenticated;

comment on view harbourview_import.v_hv_import_public_release_gate is 'Private control-layer release gate. Domain/public release remains HOLD when raw domain rows exist or control counts are unproven.';
