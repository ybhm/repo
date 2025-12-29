-- demoDB_EDC initialization (demo-only)
--
-- Goal: Create minimal demo tables + seed data with referential integrity for:
-- - Provider assets and policies
-- - Federated Catalog participant entries
-- - Consumer contracts and transfer requests
--
-- This does NOT attempt to create EDC's internal SQL store schema. It seeds a small,
-- standalone demo schema that can be used for demos/verification and future mapping.

BEGIN;

-- 1) Core participants/providers (used by FC entries and consumer references)
CREATE TABLE IF NOT EXISTS provider_participants (
  participant_id TEXT PRIMARY KEY,
  name           TEXT NOT NULL,
  dsp_url        TEXT NOT NULL,
  supported_protocols JSONB NOT NULL,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2) Provider assets
CREATE TABLE IF NOT EXISTS provider_assets (
  asset_id     TEXT PRIMARY KEY,
  name         TEXT NOT NULL,
  description  TEXT,
  data_address JSONB NOT NULL,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3) Provider policies (linked to assets)
CREATE TABLE IF NOT EXISTS provider_policies (
  policy_id   TEXT PRIMARY KEY,
  asset_id    TEXT NOT NULL REFERENCES provider_assets(asset_id) ON DELETE CASCADE,
  policy      JSONB NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 4) Federated catalog nodes (linked to known provider participants)
CREATE TABLE IF NOT EXISTS federated_catalog_nodes (
  node_id     TEXT PRIMARY KEY,
  name        TEXT NOT NULL,
  target_url  TEXT NOT NULL,
  supported_protocols JSONB NOT NULL,
  provider_participant_id TEXT NOT NULL REFERENCES provider_participants(participant_id) ON DELETE RESTRICT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 5) Consumer contracts (linked to provider + assets)
CREATE TABLE IF NOT EXISTS consumer_contracts (
  contract_id   TEXT PRIMARY KEY,
  consumer_id   TEXT NOT NULL,
  provider_id   TEXT NOT NULL REFERENCES provider_participants(participant_id) ON DELETE RESTRICT,
  asset_id      TEXT NOT NULL REFERENCES provider_assets(asset_id) ON DELETE RESTRICT,
  policy_id     TEXT NOT NULL REFERENCES provider_policies(policy_id) ON DELETE RESTRICT,
  agreement     JSONB,
  state         TEXT NOT NULL,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 6) Transfer requests (linked to contracts)
CREATE TABLE IF NOT EXISTS transfer_requests (
  transfer_id  TEXT PRIMARY KEY,
  contract_id  TEXT NOT NULL REFERENCES consumer_contracts(contract_id) ON DELETE CASCADE,
  request      JSONB NOT NULL,
  state        TEXT NOT NULL,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Clean reseed: truncate (safe after CREATE TABLE IF NOT EXISTS)
TRUNCATE TABLE
  transfer_requests,
  consumer_contracts,
  federated_catalog_nodes,
  provider_policies,
  provider_assets,
  provider_participants
RESTART IDENTITY CASCADE;

-- Seed participants (pointing at the local demo endpoints)
INSERT INTO provider_participants (participant_id, name, dsp_url, supported_protocols) VALUES
  ('provider', 'Local Provider', 'http://localhost:9193/protocol/2025-1', '["dataspace-protocol-http:2025-1"]'::jsonb),
  ('provider-2', 'Local Provider 2 (demo)', 'http://localhost:9193/protocol/2025-1', '["dataspace-protocol-http:2025-1"]'::jsonb),
  ('provider-3', 'Local Provider 3 (demo)', 'http://localhost:9193/protocol/2025-1', '["dataspace-protocol-http:2025-1"]'::jsonb);

-- Seed provider assets
INSERT INTO provider_assets (asset_id, name, description, data_address) VALUES
  ('demo-asset-1', 'Demo Asset 1', 'Example asset for local demo', '{"type":"HttpData","baseUrl":"http://example.invalid/data/1"}'::jsonb),
  ('demo-asset-2', 'Demo Asset 2', 'Example asset for local demo', '{"type":"HttpData","baseUrl":"http://example.invalid/data/2"}'::jsonb),
  ('demo-asset-3', 'Demo Asset 3', 'Example asset for local demo', '{"type":"HttpData","baseUrl":"http://example.invalid/data/3"}'::jsonb);

-- Seed policies (minimal ODRL-like JSON structures for demo storage)
INSERT INTO provider_policies (policy_id, asset_id, policy) VALUES
  ('demo-policy-1', 'demo-asset-1', '{"odrl:permission":[{"odrl:action":"use"}]}'::jsonb),
  ('demo-policy-2', 'demo-asset-2', '{"odrl:permission":[{"odrl:action":"use","odrl:constraint":{"odrl:leftOperand":"DataAccess.level","odrl:operator":"eq","odrl:rightOperand":"processing"}}]}'::jsonb),
  ('demo-policy-3', 'demo-asset-3', '{"odrl:permission":[{"odrl:action":"use","odrl:constraint":{"odrl:leftOperand":"DataAccess.level","odrl:operator":"eq","odrl:rightOperand":"sensitive"}}]}'::jsonb);

-- Seed FC nodes (should align with provider participant ids)
INSERT INTO federated_catalog_nodes (node_id, name, target_url, supported_protocols, provider_participant_id) VALUES
  ('provider', 'provider', 'http://localhost:9193/protocol/2025-1', '["dataspace-protocol-http:2025-1"]'::jsonb, 'provider'),
  ('provider-2', 'provider-2', 'http://localhost:9193/protocol/2025-1', '["dataspace-protocol-http:2025-1"]'::jsonb, 'provider-2'),
  ('provider-3', 'provider-3', 'http://localhost:9193/protocol/2025-1', '["dataspace-protocol-http:2025-1"]'::jsonb, 'provider-3');

-- Seed consumer contracts (demo-only placeholders)
INSERT INTO consumer_contracts (contract_id, consumer_id, provider_id, asset_id, policy_id, agreement, state) VALUES
  ('demo-contract-1', 'consumer', 'provider', 'demo-asset-1', 'demo-policy-1', '{"terms":"demo"}'::jsonb, 'FINALIZED'),
  ('demo-contract-2', 'consumer', 'provider', 'demo-asset-2', 'demo-policy-2', '{"terms":"demo"}'::jsonb, 'FINALIZED');

-- Seed transfer requests (demo-only placeholders)
INSERT INTO transfer_requests (transfer_id, contract_id, request, state) VALUES
  ('demo-transfer-1', 'demo-contract-1', '{"type":"HttpPull","assetId":"demo-asset-1"}'::jsonb, 'STARTED'),
  ('demo-transfer-2', 'demo-contract-2', '{"type":"HttpPull","assetId":"demo-asset-2"}'::jsonb, 'REQUESTED');

COMMIT;

-- Post-seed verification queries (kept here so wrapper can print them easily)
-- (These are safe to run multiple times.)
SELECT 'provider_participants' AS table, count(*) AS rows FROM provider_participants;
SELECT 'provider_assets' AS table, count(*) AS rows FROM provider_assets;
SELECT 'provider_policies' AS table, count(*) AS rows FROM provider_policies;
SELECT 'federated_catalog_nodes' AS table, count(*) AS rows FROM federated_catalog_nodes;
SELECT 'consumer_contracts' AS table, count(*) AS rows FROM consumer_contracts;
SELECT 'transfer_requests' AS table, count(*) AS rows FROM transfer_requests;

SELECT participant_id, dsp_url, supported_protocols FROM provider_participants ORDER BY participant_id LIMIT 5;
SELECT asset_id, name FROM provider_assets ORDER BY asset_id LIMIT 5;
SELECT policy_id, asset_id FROM provider_policies ORDER BY policy_id LIMIT 5;
SELECT node_id, target_url FROM federated_catalog_nodes ORDER BY node_id LIMIT 5;
SELECT contract_id, consumer_id, provider_id, asset_id, policy_id, state FROM consumer_contracts ORDER BY contract_id LIMIT 5;
SELECT transfer_id, contract_id, state FROM transfer_requests ORDER BY transfer_id LIMIT 5;


