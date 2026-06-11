# Harbourview Import Control-Layer Load Plan

## Objective

Introduce a private Supabase import-control layer for the completed Harbourview file-audit package without exposing uploaded-file audit metadata, contacts, source evidence, analyst notes, or domain rows to public routes.

## First PR scope

This PR adds:

1. `harbourview_import` private staging schema.
2. Source-registry and file-alias control tables.
3. Header-ready domain staging tables for later reviewed imports.
4. RLS using the existing Harbourview `public.user_roles` role model: `admin`, `operator`, `analyst`, `viewer`.
5. Validation views and SQL assertions.
6. Local/private load scripts for only:
   - `harbourview_import.stg_source_registry`
   - `harbourview_import.stg_file_aliases`
7. Public leakage regression coverage for import-staging field names.

This PR does not load company, contact, jurisdiction, regulatory-event, gatekeeper, licensed-operator, marketplace-supplier, evidence-source, or analyst-note rows.

## Private data handling

The populated CSVs from the audit package are intentionally not committed to this public repository:

- `package_data/templates/stg_source_registry.csv` — expected 468 rows.
- `package_data/templates/stg_file_aliases.csv` — expected 132 rows.

They must be copied from the private artifact only at execution time. `.gitignore` blocks committed CSVs in `package_data/templates/`.

## Import order

1. Apply `supabase/migrations/20260611123000_create_hv_import_staging_tables.sql`.
2. Apply `supabase/migrations/20260611123100_harden_hv_import_staging_rls.sql`.
3. Apply `supabase/migrations/20260611123200_add_hv_import_validation_views.sql`.
4. Copy private CSVs into `package_data/templates/` locally or inside a protected CI job.
5. Run `npm run hv-import:validate-package`.
6. Run `npm run hv-import:load-control` or the PowerShell equivalent.
7. Run `psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f scripts/harbourview-import/validate-hv-import-staging.sql`.
8. Run public leakage coverage against a local or preview URL: `npm run test:hv-import-public-leakage`.

## RLS boundaries

| Role | Source registry / aliases | Domain staging tables | Mutation |
|---|---|---|---|
| `admin` | select | select | yes |
| `operator` | select | select | yes |
| `analyst` | select | select | no |
| `viewer` | select | no | no |
| anonymous | no access | no access | no |

## Expected first-load proof

| Table | Expected rows |
|---|---:|
| `stg_source_registry` | 468 |
| `stg_file_aliases` | 132 |
| `stg_companies` | 0 |
| `stg_contacts` | 0 |
| `stg_jurisdictions` | 0 |
| `stg_regulatory_events` | 0 |
| `stg_gatekeepers` | 0 |
| `stg_licensed_operators` | 0 |
| `stg_marketplace_suppliers` | 0 |
| `stg_evidence_sources` | 0 |
| `stg_analyst_notes` | 0 |

## Public DTO rule

No raw `harbourview_import` table may be queried by public routes. Public routes must not expose:

- import schema/table names;
- source registry IDs;
- file alias IDs;
- raw source rows;
- contact names, titles, emails, phones, LinkedIn URLs;
- source URLs, evidence fields, review notes, analyst notes;
- confidence, score, priority, owner, outreach status, or private operational metadata.

## GO/HOLD gates

GO for first PR only when:

- migrations apply cleanly;
- RLS is enabled and forced on every `harbourview_import` base table;
- source registry row count is 468;
- file alias row count is 132;
- every domain staging table has zero rows;
- anonymous/public routes leak none of the import-staging forbidden strings;
- populated CSVs remain outside the public repository.

HOLD for:

- any domain table row loaded in this first PR;
- any public leakage term found in public HTML/client route responses;
- any RLS-disabled or non-forced staging table;
- any committed populated audit CSV;
- any attempt to publish DTOs before a separate reviewed import PR.
