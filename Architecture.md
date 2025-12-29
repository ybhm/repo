### 1) Project Overview

#### Background and goals
- This repository implements a **single-machine local dataspace demo** centered on **Eclipse EDC** concepts:
  - **Data discovery** (provider offers → consumer discovery)
  - **Contract negotiation** (agreement lifecycle)
  - **Transfer process orchestration** (control-plane workflow state)
- The project intentionally emphasizes **reproducibility**, **clear boundaries**, and **observable runtime state** (logs + PostgreSQL tables).

#### Target users and usage scenarios
- **Students / thesis reviewers**: understand EDC roles, APIs, and end-to-end flows with real persistence.
- **Developers**: validate connector composition, protocol behavior, and storage architecture.
- **Demo operators**: start/stop locally, verify health via HTTP-only checks, and inspect Postgres state.

#### System positioning
- **Demo / research-grade**:
  - Runs locally without Docker/Kubernetes.
  - Uses simplified authentication (API key header) and simplified identity assumptions.
  - Some modules exist in the UI but are not wired to running backend services (e.g., IdentityHub/Issuer).
- **Not production-ready** (by design):
  - No TLS hardening, no OAuth/OIDC, no multi-environment secret management.
  - Data-plane completion and EDR issuance may be partially implemented depending on runtime modules.

---

### 2) Overall Architecture

#### High-level diagram (text)
- **Browser**
  - ↔ **Vue 3 Frontend** (`frontend/`, dev server `:3000`)
    - Proxies HTTP calls to avoid CORS
- **EDC runtimes (local JVM processes)**
  - **Provider Connector** (`:9191/:9192/:9193`)
  - **Consumer Connector** (`:9291/:9292/:9293`)
  - **Federated Catalog** (`:8181`)
- **PostgreSQL** (`demoDB_EDC` on `:5432`)
  - `provider` schema: provider control-plane persistence
  - `consumer` schema: consumer control-plane persistence
  - `fc` schema: federated catalog schema prepared
  - `public` schema: demo-only seed tables for mapping/teaching

#### Component relationship summary
- **Frontend → Consumer Management API**: primary operator UX for catalog/negotiation/transfer.
- **Frontend → Federated Catalog Query API**: aggregated catalog browsing.
- **Consumer ↔ Provider via DSP Protocol API**: discovery, negotiation callbacks, and transfer orchestration messages.
- **Provider/Consumer → PostgreSQL**: durable runtime state for assets/policies/contracts/transfers.
- **Federated Catalog → currently uses H2 in-memory** for its seed directory (target node directory) in the active config.

#### Key design principles
- **Clear boundaries**: UI, runtime orchestration, protocol plane, persistence are separated.
- **Data sovereignty** (conceptual): provider publishes offers; consumer requests access; agreements govern use/transfer.
- **Replaceable artifacts**: connectors are runnable jars; configuration and scripts are environment artifacts.
- **Local reproducibility**: fixed ports, scripts with fail-fast checks, deterministic DB schemas.

---

### 3) Frontend Architecture

#### Technology stack
- **Vue 3** + **TypeScript**
- **Element Plus** (UI library)
- **Pinia** (state management)
- **Vue Router**
- **Axios** HTTP client (`frontend/src/utils/request.ts`)
- **Vite** dev server + proxy (`frontend/vite.config.ts`)

#### Code structure (high level)
- `frontend/src/api/`
  - `management.ts`: connector management API client (assets/policies/contracts/negotiations/transfers)
  - `catalog.ts`: federated catalog query client (via proxy path)
  - `identity-hub.ts`, `issuer-service.ts`: present, but backend services may not be running in this demo setup
- `frontend/src/views/`
  - `Catalog/`, `Contracts/`, `Transfers/`: core dataspace workflow UI
  - `Assets/`, `Policies/`: some pages are placeholder/under construction
  - `Identity/`, `Issuer/`: UI exists; backend wiring is a gap in this demo profile

#### Frontend ↔ backend connectivity
- The dev server proxies fixed paths to local runtimes:
  - `/api/*` → **Consumer Management API** `http://localhost:9291`
  - `/api-provider/*` → **Provider Management API** `http://localhost:9191` (optional)
  - `/api/catalog/*` → **Federated Catalog** `http://localhost:8181`
  - Optional protocol proxies:
    - `/provider-protocol/*` → `http://localhost:9193/protocol/*`
    - `/consumer-protocol/*` → `http://localhost:9293/protocol/*`
- Demo authentication behavior:
  - Axios interceptor adds `X-Api-Key` for management/catalog calls (demo-only).

#### Implemented vs missing/planned
- **Implemented (demo usable)**
  - Catalog browsing and dataset inspection
  - Initiating/polling negotiations and transfers (via management API)
- **Gaps**
  - UI is currently oriented around v3-style paths in several places; some DSP 2025-1 flows align better with v4beta endpoints.
  - Provider-side seeding is script-driven (not a polished UI workflow).
  - IdentityHub/Issuer modules are present in UI but not part of the current demo runtime set.

---

### 4) Backend Architecture (EDC Runtimes + Local Ops)

#### Runtime processes (current demo profile)
This demo runs three JVM processes (no containers):
- **Provider Connector**
  - Management: `http://localhost:9191/api/management`
  - Control: `http://localhost:9192/api/control`
  - Protocol: `http://localhost:9193/protocol`
- **Consumer Connector**
  - Management: `http://localhost:9291/api/management`
  - Control: `http://localhost:9292/api/control`
  - Protocol: `http://localhost:9293/protocol`
- **Federated Catalog**
  - Query API: `http://localhost:8181/api/catalog`

#### Backend composition and boundaries
- **Management API (operator-facing)**
  - Create/query assets, policy definitions, contract definitions
  - Request catalog from a counterparty connector
  - Initiate contract negotiations and transfer processes
  - Poll/query negotiation/transfer state
- **Protocol API (dataspace-facing)**
  - DSP well-known version listing:
    - `http://localhost:9193/protocol/.well-known/dspace-version`
    - `http://localhost:9293/protocol/.well-known/dspace-version`
  - Versioned DSP endpoints (e.g., `/2025-1`) used for protocol message exchange and callbacks
- **Federated Catalog Query API**
  - Aggregates and serves cached discovery results

#### Artifact and build strategy
- Provider and Consumer are wired to a **SQL-enabled demo connector jar** built from:
  - `Connector-main/launchers/demo-connector/build/libs/demo-connector.jar`
- The launcher was extended to include SQL persistence modules (control-plane SQL feature BOM).
- Federated Catalog is started via BaseRuntime with a classpath including its support libs.

#### Local lifecycle management (scripts)
- `edc-local-demo/scripts/start/start-all.sh`
  - Start order: **Provider → Federated Catalog → Consumer**
  - Waits for ports to listen; tails logs on failure.
- `edc-local-demo/scripts/stop/stop-all.sh`
  - Stops by PID file (reverse order).
- `edc-local-demo/scripts/health/status.sh`
  - Reports process status + listening ports + HTTP probes.

---

### 5) Database Architecture (PostgreSQL demoDB_EDC)

#### Role of PostgreSQL
- PostgreSQL provides **durable persistence** for EDC control-plane stores (provider and consumer).
- It also contains a **demo-only logical model** (public schema) useful for teaching/mapping and sample data.

#### Schema layout (current)
- **`provider` schema**: EDC tables for provider connector
- **`consumer` schema**: EDC tables for consumer connector
- **`fc` schema**: Federated Catalog table(s) prepared
- **`public` schema**: demo-only seed tables created by `edc-local-demo/db/init-demoDB_EDC.sql`

#### Major EDC tables (provider/consumer schemas)
The following tables are created in both `provider` and `consumer` schemas:
- **Core domain stores**
  - `edc_asset` (AssetIndex)
  - `edc_policydefinitions` (PolicyDefinitionStore)
  - `edc_contract_definitions` (ContractDefinitionStore)
  - `edc_contract_negotiation`, `edc_contract_agreement` (ContractNegotiationStore)
  - `edc_transfer_process` (TransferProcessStore)
  - `edc_edr_entry` (EDR entry index)
- **Supporting tables**
  - `edc_lease` (used by multiple state machines/stores)
  - `edc_policy_monitor` (policy monitor store)
  - `edc_data_plane_instance` (data-plane selector instance store)
  - `participant_context`, `edc_participant_context_config` (participant context/config stores)

The `fc` schema contains:
- `edc_target_node_directory` (Target node directory table for federated catalog)

#### Demo-only tables (public schema)
Created by `edc-local-demo/db/init-demoDB_EDC.sql`:
- `provider_participants`, `provider_assets`, `provider_policies`
- `federated_catalog_nodes`
- `consumer_contracts`, `transfer_requests`

These are **not consumed by EDC runtimes**; they exist for demo/mapping purposes.

#### Observed DB contents (runtime-level)
- Provider schema:
  - `provider.edc_asset`: 1
  - `provider.edc_policydefinitions`: 1
  - `provider.edc_contract_definitions`: 1
- Consumer schema:
  - `consumer.edc_contract_negotiation`: 4
  - `consumer.edc_contract_agreement`: 1
  - `consumer.edc_transfer_process`: 2
  - `consumer.edc_edr_entry`: 0 (EDR creation depends on full transfer completion + configured dataplane path)

#### How connectors select schemas
- Provider config uses JDBC `currentSchema=provider`
- Consumer config uses JDBC `currentSchema=consumer`

#### Platform governance/audit schema (neutral platform persistence)
In addition to EDC control-plane schemas, the demo includes a **platform governance/audit schema** that models the “neutral platform” optimizations:
- **Schema**: `platform` (in `demoDB_EDC`)
- **Design constraint**: stores only **hashes + minimal identifiers** (no raw data and no full transaction payloads)
- **Core tables**
  - `platform.participant_directory`: platform directory view (participant ID, connector DID, DSP URL)
  - `platform.catalog_anchor`: catalog payload hashes + provenance metadata snapshot
  - `platform.transaction_summary`: provider/consumer summaries (hashes + minimal identifiers)
  - `platform.transaction_record`: platform-verified facts (VERIFIED/MISMATCH)
  - `platform.compliance_proof`: connector-issued compliance log hashes (no raw logs stored)
  - `platform.audit_anchor_chain`: append-only hash chain (blockchain-style audit anchor, off-chain)

#### Governance/audit scripts (how to run)
All scripts are intentionally **HTTP/DB only** and keep the platform **out of data transfer**:
- **Init platform audit schema**
  - `edc-local-demo/scripts/db/init-platform-audit-schema.sh`
- **Seed platform participant directory (DID + DSP URL)**
  - `edc-local-demo/scripts/audit/platform-sync-directory.sh`
- **Catalog anchoring (logical centralization + verifiable source)**
  - `edc-local-demo/scripts/audit/platform-record-catalog.sh`
  - Writes: `platform.catalog_anchor` + `platform.audit_anchor_chain`
  - Optional ledger file: `edc-local-demo/runtime/platform/data/audit-ledger.ndjson`
- **Three-party consensus transaction recording**
  - Connector-side summary (simulated): `edc-local-demo/scripts/audit/connector-generate-transaction-summary.sh`
  - Platform verify+record: `edc-local-demo/scripts/audit/platform-verify-transaction-summaries.sh`
  - Writes: `platform.transaction_summary`, `platform.transaction_record`, and audit anchors
- **Policy compliance proof mechanism**
  - `edc-local-demo/scripts/audit/platform-anchor-compliance.sh <participant> <transferprocess_id> <log_file>`
  - Writes: `platform.compliance_proof` + audit anchors

---

### 6) Data Flow & Interaction

#### End-to-end flow (conceptual)
- **UI → Consumer management API**
  - User requests catalog/negotiation/transfer
- **Consumer → Provider protocol API (DSP)**
  - Catalog request to provider
  - Contract negotiation messages and callbacks
  - Agreement creation and transfer orchestration messages
- **Provider/Consumer → PostgreSQL**
  - Provider persists offers (assets/policies/contract definitions)
  - Consumer persists negotiation + agreement + transfer process state
- **UI polls management APIs**
  - Shows current state of negotiations and transfers

#### Typical use cases
- **Provider seeding (offer creation)**
  - Script-driven: creates asset, policy definition, contract definition via provider management API
  - Persists into `provider.edc_asset`, `provider.edc_policydefinitions`, `provider.edc_contract_definitions`
- **Catalog discovery**
  - Consumer requests provider catalog using management API catalog request
  - Provider responds via DSP protocol endpoint(s)
- **Contract negotiation**
  - Consumer initiates negotiation via management API
  - Provider sends agreement callbacks to consumer protocol endpoint
  - Agreement persists into `consumer.edc_contract_agreement`
- **Transfer process**
  - Consumer creates transfer process via management API
  - Transfer process persists into `consumer.edc_transfer_process`
  - EDR generation depends on successful progression and configuration (may be absent in demo profile)

#### Validation, authorization, logging
- **Validation**
  - Strong JSON/JSON-LD validation at management and protocol boundaries
  - Missing/incorrect JSON-LD contexts can cause 400s (demo troubleshooting relies on logs)
- **Authorization**
  - Demo uses API key header for management APIs (not production security)
- **Logging**
  - Component logs live under `edc-local-demo/runtime/*/logs/`
  - Scripts provide minimal health probes and port checks

---

### 7) Current Limitations and Gaps

- **Federated Catalog persistence**
  - FC is currently configured with **H2 in-memory** datasource and a seed SQL file for the node directory.
  - A Postgres `fc` schema exists, but FC is not yet configured to use it in the active runtime config.
- **Version alignment complexity**
  - DSP supports multiple versions; some interactions are easiest with **DSP 2025-1** and **v4beta management APIs**.
  - Frontend service layer primarily targets v3 patterns in several places.
- **Transfer completion / EDR**
  - Transfer processes can be created and persisted, but **EDR entries may remain empty** in demo mode without a complete dataplane execution path and provisioning.
- **Demo-only security**
  - Local credentials and API keys are simplified and stored in configuration.
  - No TLS and no identity infrastructure is enabled in the current runtime profile.
- **UI module mismatch**
  - IdentityHub/Issuer pages exist in UI, but the corresponding services are not part of the running demo composition.

---

### 8) Future Improvements

#### Functional enhancements
- Upgrade frontend API layer to support **v4beta** endpoints for DSP 2025-1 flows.
- Add UI-based provider seeding (assets/policies/contracts) using `/api-provider`.
- Provide one “golden path” demo script: seed → discover → negotiate → transfer (with clear output).

#### Architectural evolution
- Move Federated Catalog target node directory from H2 to **Postgres (`fc.edc_target_node_directory`)**.
- Add a minimal, well-defined dataplane setup so transfer state progresses and **EDR entries** are produced reliably.
- Introduce environment profiles (dev/test/demo) and remove credentials from committed configs.

#### Database and performance
- Add retention policies / cleanup scripts for high-churn tables (negotiations/transfers).
- Add monitoring dashboards based on Postgres queries (counts by state, error rates).
- Evaluate indexing strategy for large-scale catalogs and process histories.

---

### Appendix A: Ports and endpoints (current)

- **Frontend**
  - `http://localhost:3000`

- **Provider connector**
  - Management: `http://localhost:9191/api/management`
  - Control: `http://localhost:9192/api/control`
  - Protocol: `http://localhost:9193/protocol`
  - DSP well-known: `http://localhost:9193/protocol/.well-known/dspace-version`

- **Consumer connector**
  - Management: `http://localhost:9291/api/management`
  - Control: `http://localhost:9292/api/control`
  - Protocol: `http://localhost:9293/protocol`
  - DSP well-known: `http://localhost:9293/protocol/.well-known/dspace-version`

- **Federated Catalog**
  - Catalog query: `http://localhost:8181/api/catalog/v1alpha/catalog/query`

- **PostgreSQL**
  - `localhost:5432`, database `demoDB_EDC`
  - Schemas: `provider`, `consumer`, `fc`, `public`

