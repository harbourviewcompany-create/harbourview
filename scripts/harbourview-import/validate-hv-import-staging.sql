-- Harbourview import staging validation
-- Run after migrations and after loading only stg_source_registry + stg_file_aliases.
-- Expected first-load proof:
--   stg_source_registry = 468
--   stg_file_aliases = 132
--   all domain staging tables = 0
--   RLS enabled + forced on every harbourview_import table

select * from harbourview_import.v_hv_import_load_status order by table_name;
select * from harbourview_import.v_hv_import_decision_counts order by import_decision_category;
select * from harbourview_import.v_hv_import_rls_status order by table_name;
select * from harbourview_import.v_hv_import_role_access_matrix order by role_name;
select * from harbourview_import.v_hv_import_public_release_gate;

-- Hard assertions. Any returned row is a failed validation gate.
select 'FAIL: expected 468 source registry rows' as failure
where (select row_count from harbourview_import.v_hv_import_load_status where table_name = 'stg_source_registry') <> 468;

select 'FAIL: expected 132 file alias rows' as failure
where (select row_count from harbourview_import.v_hv_import_load_status where table_name = 'stg_file_aliases') <> 132;

select 'FAIL: domain staging table has rows during control-layer-only load: ' || table_name as failure
from harbourview_import.v_hv_import_domain_table_counts
where row_count <> 0;

select 'FAIL: RLS not enabled/forced on ' || schema_name || '.' || table_name as failure
from harbourview_import.v_hv_import_rls_status
where rls_enabled is not true or force_rls is not true;

select 'FAIL: public release gate did not return expected control-layer GO/HOLD split' as failure
where not exists (
  select 1
  from harbourview_import.v_hv_import_public_release_gate
  where gate_status = 'GO: control-layer load only; public domain release remains HOLD'
);
