<#
Loads only the Harbourview import control tables:
  harbourview_import.stg_source_registry
  harbourview_import.stg_file_aliases

The populated CSVs are private audit artifacts and are intentionally .gitignored.
Copy them locally from the private canonical import package into:
  package_data/templates/stg_source_registry.csv
  package_data/templates/stg_file_aliases.csv

Required environment:
  DATABASE_URL - Supabase Postgres connection string with migration/load privileges.
  psql        - PostgreSQL CLI available on PATH.
#>

$ErrorActionPreference = "Stop"

if (-not $env:DATABASE_URL) {
  throw "Set DATABASE_URL to a Supabase Postgres connection string with migration/load privileges."
}

$PackageDir = if ($env:PACKAGE_DIR) { $env:PACKAGE_DIR } else { "./package_data" }
$SourceRegistryCsv = if ($env:SOURCE_REGISTRY_CSV) { $env:SOURCE_REGISTRY_CSV } else { Join-Path $PackageDir "templates/stg_source_registry.csv" }
$FileAliasesCsv = if ($env:FILE_ALIASES_CSV) { $env:FILE_ALIASES_CSV } else { Join-Path $PackageDir "templates/stg_file_aliases.csv" }

if (-not (Test-Path $SourceRegistryCsv)) {
  throw "Missing source registry CSV: $SourceRegistryCsv"
}
if (-not (Test-Path $FileAliasesCsv)) {
  throw "Missing file aliases CSV: $FileAliasesCsv"
}

$SourceRegistryCsvSql = ($SourceRegistryCsv -replace "'", "''")
$FileAliasesCsvSql = ($FileAliasesCsv -replace "'", "''")

$Sql = @"
begin;

create temp table tmp_hv_source_registry (
  source_registry_id text,
  batch text,
  source_path text,
  file_ext text,
  size_bytes text,
  sha256 text,
  dataset_type text,
  row_count text,
  column_count text,
  best_sheet_or_format text,
  public_safe_classification text,
  target_tables text,
  import_decision_category text,
  decision text,
  decision_reason text,
  release_gate text,
  content_verified_finding text,
  created_at text
) on commit drop;

\copy tmp_hv_source_registry from '$SourceRegistryCsvSql' with (format csv, header true)

insert into harbourview_import.stg_source_registry (
  source_registry_id,
  batch,
  source_path,
  file_ext,
  size_bytes,
  sha256,
  dataset_type,
  row_count,
  column_count,
  best_sheet_or_format,
  public_safe_classification,
  target_tables,
  import_decision_category,
  decision,
  decision_reason,
  release_gate,
  content_verified_finding,
  created_at
)
select
  source_registry_id,
  batch,
  source_path,
  nullif(file_ext, ''),
  nullif(size_bytes, '')::bigint,
  nullif(sha256, ''),
  nullif(dataset_type, ''),
  nullif(row_count, '')::integer,
  nullif(column_count, '')::integer,
  nullif(best_sheet_or_format, ''),
  coalesce(nullif(public_safe_classification, ''), 'admin-only by default'),
  nullif(target_tables, ''),
  case
    when import_decision_category = 'canonical/staging candidate' then 'canonical/staging candidate'
    when import_decision_category = 'canonical' then 'canonical'
    else import_decision_category
  end,
  nullif(decision, ''),
  nullif(decision_reason, ''),
  nullif(release_gate, ''),
  nullif(content_verified_finding, ''),
  coalesce(nullif(created_at, '')::timestamptz, now())
from tmp_hv_source_registry
on conflict (source_registry_id) do update set
  batch = excluded.batch,
  source_path = excluded.source_path,
  file_ext = excluded.file_ext,
  size_bytes = excluded.size_bytes,
  sha256 = excluded.sha256,
  dataset_type = excluded.dataset_type,
  row_count = excluded.row_count,
  column_count = excluded.column_count,
  best_sheet_or_format = excluded.best_sheet_or_format,
  public_safe_classification = excluded.public_safe_classification,
  target_tables = excluded.target_tables,
  import_decision_category = excluded.import_decision_category,
  decision = excluded.decision,
  decision_reason = excluded.decision_reason,
  release_gate = excluded.release_gate,
  content_verified_finding = excluded.content_verified_finding,
  loaded_at = now();

create temp table tmp_hv_file_aliases (
  file_alias_id text,
  source_registry_id text,
  canonical_source_registry_id text,
  alias_path text,
  canonical_path text,
  alias_reason text,
  exact_duplicate_group_id text,
  probable_version_group_id text,
  alias_sha256 text,
  created_at text
) on commit drop;

\copy tmp_hv_file_aliases from '$FileAliasesCsvSql' with (format csv, header true)

insert into harbourview_import.stg_file_aliases (
  file_alias_id,
  source_registry_id,
  canonical_source_registry_id,
  alias_path,
  canonical_path,
  alias_reason,
  exact_duplicate_group_id,
  probable_version_group_id,
  alias_sha256,
  created_at
)
select
  file_alias_id,
  source_registry_id,
  nullif(canonical_source_registry_id, ''),
  alias_path,
  nullif(canonical_path, ''),
  alias_reason,
  nullif(exact_duplicate_group_id, ''),
  nullif(probable_version_group_id, ''),
  nullif(alias_sha256, ''),
  coalesce(nullif(created_at, '')::timestamptz, now())
from tmp_hv_file_aliases
where source_registry_id in (select source_registry_id from harbourview_import.stg_source_registry)
on conflict (file_alias_id) do update set
  source_registry_id = excluded.source_registry_id,
  canonical_source_registry_id = excluded.canonical_source_registry_id,
  alias_path = excluded.alias_path,
  canonical_path = excluded.canonical_path,
  alias_reason = excluded.alias_reason,
  exact_duplicate_group_id = excluded.exact_duplicate_group_id,
  probable_version_group_id = excluded.probable_version_group_id,
  alias_sha256 = excluded.alias_sha256,
  loaded_at = now();

commit;
"@

$Sql | psql $env:DATABASE_URL -v ON_ERROR_STOP=1
Write-Output "Loaded Harbourview source registry and file aliases. Domain staging tables were not loaded."
