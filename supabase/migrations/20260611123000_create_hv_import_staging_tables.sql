-- Harbourview import staging schema
-- First PR scope: create private staging/control tables only. No domain rows are loaded by migrations.

create extension if not exists pgcrypto;

create schema if not exists harbourview_import;
comment on schema harbourview_import is 'Private Harbourview import staging schema. Do not expose raw rows to public routes.';

revoke all on schema harbourview_import from public;
revoke all on schema harbourview_import from anon;
revoke all on schema harbourview_import from authenticated;
grant usage on schema harbourview_import to authenticated;
grant usage on schema harbourview_import to service_role;

create table if not exists harbourview_import.stg_source_registry (
  source_registry_id text primary key,
  batch text not null,
  source_path text not null,
  file_ext text,
  size_bytes bigint,
  sha256 text,
  dataset_type text,
  row_count integer,
  column_count integer,
  best_sheet_or_format text,
  public_safe_classification text not null default 'admin-only by default',
  target_tables text,
  import_decision_category text not null check (import_decision_category in ('canonical','canonical/staging candidate','enrichment-only','archive-only','excluded')),
  decision text,
  decision_reason text,
  release_gate text,
  content_verified_finding text,
  created_at timestamptz not null default now(),
  loaded_at timestamptz not null default now()
);
comment on table harbourview_import.stg_source_registry is 'Content-audited source-file registry from Harbourview audit Batches 1-8. Private control table.';

create table if not exists harbourview_import.stg_file_aliases (
  file_alias_id text primary key,
  source_registry_id text not null references harbourview_import.stg_source_registry(source_registry_id) on delete cascade,
  canonical_source_registry_id text references harbourview_import.stg_source_registry(source_registry_id) on delete set null,
  alias_path text not null,
  canonical_path text,
  alias_reason text not null,
  exact_duplicate_group_id text,
  probable_version_group_id text,
  alias_sha256 text,
  created_at timestamptz not null default now(),
  loaded_at timestamptz not null default now()
);
comment on table harbourview_import.stg_file_aliases is 'Duplicate, alias, and probable-version relationships from the file audit. Private control table.';

create table if not exists harbourview_import.stg_companies (
  company_id uuid primary key default gen_random_uuid(),
  source_registry_id text not null references harbourview_import.stg_source_registry(source_registry_id),
  source_row_hash text not null,
  company_name text not null,
  normalized_company_key text not null,
  alias_names text[],
  country text,
  country_iso2 text,
  country_iso3 text,
  province_state_region text,
  city text,
  website_url text,
  website_domain text,
  company_segment text,
  licence_status text,
  licence_type text,
  marketplace_category text,
  public_description text,
  private_notes text,
  source_review_status text not null default 'review_pending',
  public_visibility_allowed boolean not null default false,
  raw_source_row_json jsonb,
  created_at timestamptz not null default now(),
  unique (source_registry_id, source_row_hash)
);

create table if not exists harbourview_import.stg_contacts (
  contact_id uuid primary key default gen_random_uuid(),
  source_registry_id text not null references harbourview_import.stg_source_registry(source_registry_id),
  source_row_hash text not null,
  full_name text,
  first_name text,
  last_name text,
  title text,
  company_name text,
  normalized_company_key text,
  email text,
  phone text,
  linkedin_url text,
  country text,
  region text,
  contact_role text,
  confidence_score numeric,
  outreach_status text,
  source_contact_url text,
  privacy_classification text not null default 'admin_only',
  notes text,
  raw_source_row_json jsonb,
  created_at timestamptz not null default now(),
  unique (source_registry_id, source_row_hash)
);

create table if not exists harbourview_import.stg_jurisdictions (
  jurisdiction_id uuid primary key default gen_random_uuid(),
  source_registry_id text not null references harbourview_import.stg_source_registry(source_registry_id),
  source_row_hash text not null,
  jurisdiction_name text not null,
  normalized_jurisdiction_key text not null,
  jurisdiction_type text not null,
  parent_jurisdiction_name text,
  iso_alpha2 text,
  iso_alpha3 text,
  un_m49_code text,
  un_region text,
  un_subregion text,
  official_languages text[],
  medical_cannabis_status text,
  adult_use_status text,
  hemp_status text,
  import_allowed_status text,
  export_allowed_status text,
  primary_regulator_name text,
  primary_regulator_url text,
  source_review_status text not null default 'review_pending',
  public_visibility_allowed boolean not null default false,
  analyst_notes text,
  raw_source_row_json jsonb,
  created_at timestamptz not null default now(),
  unique (source_registry_id, source_row_hash)
);

create table if not exists harbourview_import.stg_regulatory_events (
  regulatory_event_id uuid primary key default gen_random_uuid(),
  source_registry_id text not null references harbourview_import.stg_source_registry(source_registry_id),
  source_row_hash text not null,
  jurisdiction_key text not null,
  event_date date,
  event_type text,
  title text not null,
  summary text,
  policy_area text,
  source_url text,
  source_name text,
  source_published_date date,
  effective_date date,
  review_status text not null default 'review_pending',
  public_visibility_allowed boolean not null default false,
  analyst_notes text,
  raw_source_row_json jsonb,
  created_at timestamptz not null default now(),
  unique (source_registry_id, source_row_hash)
);

create table if not exists harbourview_import.stg_gatekeepers (
  gatekeeper_id uuid primary key default gen_random_uuid(),
  source_registry_id text not null references harbourview_import.stg_source_registry(source_registry_id),
  source_row_hash text not null,
  organization_name text not null,
  normalized_organization_key text not null,
  organization_type text,
  jurisdiction_key text,
  role_in_market text,
  decision_area text,
  website_url text,
  public_contact_page text,
  linkedin_company_url text,
  contact_person_name text,
  contact_title text,
  email text,
  phone text,
  priority text,
  confidence_score numeric,
  review_status text not null default 'review_pending',
  public_visibility_allowed boolean not null default false,
  admin_notes text,
  raw_source_row_json jsonb,
  created_at timestamptz not null default now(),
  unique (source_registry_id, source_row_hash)
);

create table if not exists harbourview_import.stg_licensed_operators (
  licensed_operator_id uuid primary key default gen_random_uuid(),
  source_registry_id text not null references harbourview_import.stg_source_registry(source_registry_id),
  source_row_hash text not null,
  operator_name text not null,
  normalized_operator_key text not null,
  jurisdiction_key text not null,
  licence_authority text,
  licence_number text,
  licence_type text,
  licence_status text,
  licence_issue_date date,
  licence_expiry_date date,
  facility_city text,
  facility_region text,
  website_url text,
  source_url text,
  source_review_status text not null default 'review_pending',
  public_visibility_allowed boolean not null default false,
  admin_contact_email text,
  admin_contact_phone text,
  admin_notes text,
  raw_source_row_json jsonb,
  created_at timestamptz not null default now(),
  unique (source_registry_id, source_row_hash)
);

create table if not exists harbourview_import.stg_marketplace_suppliers (
  supplier_id uuid primary key default gen_random_uuid(),
  source_registry_id text not null references harbourview_import.stg_source_registry(source_registry_id),
  source_row_hash text not null,
  supplier_name text not null,
  normalized_supplier_key text not null,
  country text,
  region text,
  marketplace_category text not null,
  products_sold text,
  capabilities text,
  certifications text,
  website_url text,
  public_contact_page text,
  email text,
  phone text,
  linkedin_company_url text,
  rfq_available boolean,
  verification_status text not null default 'review_pending',
  public_visibility_allowed boolean not null default false,
  admin_notes text,
  raw_source_row_json jsonb,
  created_at timestamptz not null default now(),
  unique (source_registry_id, source_row_hash)
);

create table if not exists harbourview_import.stg_evidence_sources (
  evidence_source_id uuid primary key default gen_random_uuid(),
  source_registry_id text not null references harbourview_import.stg_source_registry(source_registry_id),
  target_table text not null,
  target_record_key text not null,
  source_url text,
  source_name text,
  source_type text,
  captured_at timestamptz,
  source_date date,
  evidence_summary text,
  evidence_hash text,
  review_status text not null default 'review_pending',
  public_citable boolean not null default false,
  admin_only_reason text,
  created_at timestamptz not null default now()
);

create table if not exists harbourview_import.stg_analyst_notes (
  analyst_note_id uuid primary key default gen_random_uuid(),
  source_registry_id text not null references harbourview_import.stg_source_registry(source_registry_id),
  target_table text not null,
  target_record_key text not null,
  note_type text not null,
  note text not null,
  confidence_score numeric,
  author text,
  review_status text not null default 'review_pending',
  admin_only_reason text not null default 'analyst note',
  created_at timestamptz not null default now()
);

comment on table harbourview_import.stg_companies is 'Private company staging. Public DTO requires review, allowlist, and leakage proof.';
comment on table harbourview_import.stg_contacts is 'Private contact/outreach intelligence. Never public-route safe.';
comment on table harbourview_import.stg_jurisdictions is 'Private jurisdiction/regulatory staging. Public DTO requires source verification.';
comment on table harbourview_import.stg_regulatory_events is 'Private regulatory-event staging. Public signals require citable reviewed evidence.';
comment on table harbourview_import.stg_gatekeepers is 'Private gatekeeper/counterparty staging. Contact and priority fields are admin-only.';
comment on table harbourview_import.stg_licensed_operators is 'Private licensed-operator staging. Public operator DTO requires official source review.';
comment on table harbourview_import.stg_marketplace_suppliers is 'Private supplier staging. Public listings require supplier approval and contact redaction.';
comment on table harbourview_import.stg_evidence_sources is 'Private evidence/provenance staging.';
comment on table harbourview_import.stg_analyst_notes is 'Private analyst notes. Never public.';

create index if not exists idx_hv_import_source_registry_decision on harbourview_import.stg_source_registry(import_decision_category);
create index if not exists idx_hv_import_source_registry_dataset_type on harbourview_import.stg_source_registry(dataset_type);
create index if not exists idx_hv_import_file_aliases_source on harbourview_import.stg_file_aliases(source_registry_id);
create index if not exists idx_hv_import_companies_key on harbourview_import.stg_companies(normalized_company_key);
create index if not exists idx_hv_import_contacts_company_key on harbourview_import.stg_contacts(normalized_company_key);
create index if not exists idx_hv_import_contacts_email on harbourview_import.stg_contacts(lower(email)) where email is not null;
create index if not exists idx_hv_import_jurisdictions_key on harbourview_import.stg_jurisdictions(normalized_jurisdiction_key);
create index if not exists idx_hv_import_regulatory_events_jurisdiction on harbourview_import.stg_regulatory_events(jurisdiction_key);
create index if not exists idx_hv_import_gatekeepers_org_key on harbourview_import.stg_gatekeepers(normalized_organization_key);
create index if not exists idx_hv_import_licensed_operators_key on harbourview_import.stg_licensed_operators(normalized_operator_key);
create index if not exists idx_hv_import_suppliers_key on harbourview_import.stg_marketplace_suppliers(normalized_supplier_key);
create index if not exists idx_hv_import_evidence_sources_target on harbourview_import.stg_evidence_sources(target_table, target_record_key);
