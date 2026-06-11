#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';

const packageDir = process.env.PACKAGE_DIR || './package_data';
const sourcePath = process.env.SOURCE_REGISTRY_CSV || path.join(packageDir, 'templates', 'stg_source_registry.csv');
const aliasPath = process.env.FILE_ALIASES_CSV || path.join(packageDir, 'templates', 'stg_file_aliases.csv');

function parseCsv(text) {
  const rows = [];
  let row = [];
  let field = '';
  let inQuotes = false;

  for (let i = 0; i < text.length; i += 1) {
    const c = text[i];
    const n = text[i + 1];
    if (inQuotes) {
      if (c === '"' && n === '"') {
        field += '"';
        i += 1;
      } else if (c === '"') {
        inQuotes = false;
      } else {
        field += c;
      }
    } else if (c === '"') {
      inQuotes = true;
    } else if (c === ',') {
      row.push(field);
      field = '';
    } else if (c === '\n') {
      row.push(field);
      rows.push(row);
      row = [];
      field = '';
    } else if (c !== '\r') {
      field += c;
    }
  }

  if (field.length || row.length) {
    row.push(field);
    rows.push(row);
  }

  const [headers, ...body] = rows.filter((candidate) => candidate.some((value) => value !== ''));
  if (!headers) return [];
  return body.map((candidate) => Object.fromEntries(headers.map((header, index) => [header, candidate[index] ?? ''])));
}

function assert(condition, message) {
  if (!condition) {
    console.error(`FAIL: ${message}`);
    process.exitCode = 1;
  }
}

assert(fs.existsSync(sourcePath), `Missing source registry CSV at ${sourcePath}`);
assert(fs.existsSync(aliasPath), `Missing file aliases CSV at ${aliasPath}`);

if (!fs.existsSync(sourcePath) || !fs.existsSync(aliasPath)) {
  process.exit(1);
}

const sources = parseCsv(fs.readFileSync(sourcePath, 'utf8'));
const aliases = parseCsv(fs.readFileSync(aliasPath, 'utf8'));
const sourceIds = new Set(sources.map((row) => row.source_registry_id));
const aliasIds = new Set(aliases.map((row) => row.file_alias_id));

assert(sources.length === 468, `Expected 468 source rows, found ${sources.length}`);
assert(aliases.length === 132, `Expected 132 alias rows, found ${aliases.length}`);
assert(sourceIds.size === sources.length, 'source_registry_id values must be unique');
assert(aliasIds.size === aliases.length, 'file_alias_id values must be unique');
assert([...sourceIds].every((id) => id.startsWith('src_')), 'source_registry_id values must be text IDs beginning src_');
assert([...aliasIds].every((id) => id.startsWith('alias_')), 'file_alias_id values must be text IDs beginning alias_');
assert(aliases.every((row) => sourceIds.has(row.source_registry_id)), 'Every alias source_registry_id must exist in source registry');
assert(
  aliases.every((row) => !row.canonical_source_registry_id || sourceIds.has(row.canonical_source_registry_id)),
  'Every non-empty canonical_source_registry_id must exist in source registry',
);

const decisionCounts = sources.reduce((acc, row) => {
  const decision = row.import_decision_category || 'unknown';
  acc[decision] = (acc[decision] || 0) + 1;
  return acc;
}, {});

const result = {
  ok: process.exitCode ? false : true,
  sourceRegistryRows: sources.length,
  fileAliasRows: aliases.length,
  decisionCounts,
};

console.log(JSON.stringify(result, null, 2));
if (process.exitCode) process.exit(process.exitCode);
