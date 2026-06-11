import { expect, test } from '@playwright/test';

const baseURL = process.env.HARBOURVIEW_PUBLIC_BASE_URL || process.env.PLAYWRIGHT_BASE_URL || 'http://localhost:3000';
const routes = (process.env.HARBOURVIEW_PUBLIC_ROUTES || '/,/marketplace,/signals,/intelligence,/marketplace/listings')
  .split(',')
  .map((route) => route.trim())
  .filter(Boolean);

const forbidden = [
  'harbourview_import',
  'stg_source_registry',
  'stg_file_aliases',
  'stg_companies',
  'stg_contacts',
  'stg_jurisdictions',
  'stg_regulatory_events',
  'stg_gatekeepers',
  'stg_licensed_operators',
  'stg_marketplace_suppliers',
  'stg_evidence_sources',
  'stg_analyst_notes',
  'source_registry_id',
  'source_row_hash',
  'raw_source_row_json',
  'private_notes',
  'analyst_notes',
  'admin_notes',
  'admin_contact_email',
  'admin_contact_phone',
  'contact_person_name',
  'contact_title',
  'linkedin_url',
  'linkedin_company_url',
  'confidence_score',
  'outreach_status',
  'sourceEvidence',
  'provenanceSummary',
  'internalReviewNotes',
  'reviewedBy',
  'lastReviewedAt',
  'nextReviewDueAt',
];

test.describe('Harbourview import staging public leakage guard', () => {
  for (const route of routes) {
    test(`public route does not leak private import fields: ${route}`, async ({ request }) => {
      const response = await request.get(`${baseURL}${route}`);
      expect(response.status(), `${route} should be reachable for leakage inspection`).toBeLessThan(500);
      const body = await response.text();
      const haystack = body.toLowerCase();
      const matches = forbidden.filter((term) => haystack.includes(term.toLowerCase()));
      expect(matches, `Forbidden private import terms leaked on ${route}: ${matches.join(', ')}`).toEqual([]);
    });
  }
});
