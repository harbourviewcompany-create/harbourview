# Harbourview Import Control-Layer PR Evidence

## Changed scope

This branch adds a private import-control layer and supporting scripts/tests. It does not add public data routes or load domain rows.

## Static package proof

Private package validation performed outside the public repo artifact:

- Source registry CSV rows: 468
- File alias CSV rows: 132
- Decision counts:
  - enrichment-only: 317
  - canonical/staging candidate: 65
  - archive-only: 74
  - excluded: 12

The populated CSVs were not committed because the repository is public and the CSVs contain uploaded-file audit metadata.

## Required live DB evidence

Run after applying migrations with Supabase credentials:

```bash
npm run hv-import:validate-package
npm run hv-import:load-control
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f scripts/harbourview-import/validate-hv-import-staging.sql
```

Expected results:

- `harbourview_import.stg_source_registry`: 468 rows
- `harbourview_import.stg_file_aliases`: 132 rows
- all other `harbourview_import.stg_*` domain tables: 0 rows
- every base table in `harbourview_import`: RLS enabled and forced
- `v_hv_import_public_release_gate`: `GO: control-layer load only; public domain release remains HOLD`

## Required leakage evidence

Run against local or preview:

```bash
npm run test:hv-import-public-leakage
```

Expected result: no public route contains import staging schema/table/field names or private source/contact/evidence terms.

## Current branch status

- Static package shape: GO
- GitHub branch implementation: GO for review
- Live Supabase migration/load proof: HOLD until credentials/environment run
- Domain import: HOLD
- Public DTO release: HOLD
