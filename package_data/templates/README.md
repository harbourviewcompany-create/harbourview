# Harbourview private import templates

This directory is intentionally kept in the repository without the populated CSV files.

The populated files from the private audit package are required only at load time:

- `stg_source_registry.csv` — expected 468 rows
- `stg_file_aliases.csv` — expected 132 rows

Do not commit those CSVs to this public repository. They contain private uploaded-file audit metadata and must remain in the local/private import package artifact.

To run the control-layer load, copy the private CSVs into this directory locally, then run:

```bash
npm run hv-import:validate-package
npm run hv-import:load-control
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f scripts/harbourview-import/validate-hv-import-staging.sql
```

The first import pass loads only `harbourview_import.stg_source_registry` and `harbourview_import.stg_file_aliases`. All domain staging tables must remain at zero rows until a separate reviewed import PR is approved.
