-- Platform governance + audit schema (demo/research-grade)
--
-- Purpose:
-- - Keep the platform neutral: store only verifiable facts and hashes (no business data payloads)
-- - Support catalog anchoring, three-party transaction consensus, and compliance-proof anchoring
-- - Provide an append-only hash chain ("blockchain-style audit anchor") without executing business logic on-chain
--
-- IMPORTANT:
-- - Raw data is never stored here.
-- - Full transaction details are not stored here.

BEGIN;

CREATE SCHEMA IF NOT EXISTS platform;

-- Participant directory (platform view)
CREATE TABLE IF NOT EXISTS platform.participant_directory (
  participant_id   TEXT PRIMARY KEY,
  connector_did    TEXT NOT NULL,
  dsp_url          TEXT NOT NULL,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Catalog anchors: platform stores only hashes and provenance metadata
CREATE TABLE IF NOT EXISTS platform.catalog_anchor (
  anchor_id        TEXT PRIMARY KEY,
  source           TEXT NOT NULL, -- e.g., 'federated-catalog'
  catalog_hash     TEXT NOT NULL, -- SHA-256 hex
  meta             JSONB NOT NULL DEFAULT '{}'::jsonb, -- includes participant IDs, connector DIDs, etc.
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Transaction summaries (provider/consumer issued)
CREATE TABLE IF NOT EXISTS platform.transaction_summary (
  summary_id       TEXT PRIMARY KEY,
  role             TEXT NOT NULL CHECK (role IN ('provider','consumer')),
  agreement_id     TEXT NOT NULL,
  asset_id         TEXT NOT NULL,
  ts_millis        BIGINT NOT NULL,
  policy_hash      TEXT NOT NULL, -- SHA-256 hex of canonical policy JSON
  summary_hash     TEXT NOT NULL, -- SHA-256 hex of canonical summary JSON
  meta             JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS transaction_summary_agreement_idx
  ON platform.transaction_summary (agreement_id);

-- Platform consensus record: stores only mutually confirmed facts and hashes
CREATE TABLE IF NOT EXISTS platform.transaction_record (
  record_id            TEXT PRIMARY KEY,
  agreement_id         TEXT NOT NULL,
  asset_id             TEXT NOT NULL,
  provider_participant TEXT NOT NULL,
  consumer_participant TEXT NOT NULL,
  policy_hash          TEXT NOT NULL,
  provider_summary_hash TEXT NOT NULL,
  consumer_summary_hash TEXT NOT NULL,
  status               TEXT NOT NULL CHECK (status IN ('VERIFIED','MISMATCH')),
  verified_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Immutable audit anchor chain (blockchain-style anchoring, but off-chain and minimal)
-- Each new anchor commits to the previous anchor hash + the payload hash.
CREATE TABLE IF NOT EXISTS platform.audit_anchor_chain (
  anchor_seq       BIGSERIAL PRIMARY KEY,
  prev_chain_hash  TEXT,
  payload_hash     TEXT NOT NULL,
  chain_hash       TEXT NOT NULL,
  payload_type     TEXT NOT NULL, -- e.g., 'catalog','transaction','compliance'
  payload_ref      TEXT NOT NULL, -- foreign reference id (not enforced to keep minimal coupling)
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Policy compliance proofs (connector-issued; platform stores only hashes and minimal references)
CREATE TABLE IF NOT EXISTS platform.compliance_proof (
  proof_id            TEXT PRIMARY KEY,
  participant_id      TEXT NOT NULL,
  transfer_process_id TEXT NOT NULL,
  log_hash            TEXT NOT NULL, -- SHA-256 hex
  meta                JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMIT;


