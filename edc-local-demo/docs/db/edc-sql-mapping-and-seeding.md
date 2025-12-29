# Mapping demo tables → EDC SQL stores (PostgreSQL) + recommended seeding flow

This document maps the custom demo tables in `demoDB_EDC` to **EDC’s actual SQL storage architecture**, and proposes a practical, low-risk way to seed **real EDC tables** without guessing internal JSON formats.

## 1) What EDC actually stores in Postgres (control-plane)

EDC persists state by **domain store** (not “a catalog table”):

- **Assets (AssetIndex)**: `edc_asset`
- **Policy definitions (PolicyDefinitionStore)**: `edc_policydefinitions`
- **Contract definitions (ContractDefinitionStore)**: `edc_contract_definitions`
- **Contract negotiations + agreements (ContractNegotiationStore)**: `edc_contract_negotiation`, `edc_contract_agreement` (and `edc_lease`)
- **Transfer processes (TransferProcessStore)**: `edc_transfer_process` (and `edc_lease`)
- **EDR index**: `edc_edr_entry` (token material typically lives in Vault; table is the index)
- **Participant context (optional multi-tenancy boundary)**: `participant_context` (+ `edc_participant_context_config`)

Federated Catalog (FC):

- **Target nodes to crawl (TargetNodeDirectory)**: `edc_target_node_directory`

## 2) Mapping your custom demo tables

Your current demo seeding script creates:

- `provider_assets`
- `provider_policies`
- `provider_participants`
- `federated_catalog_nodes`
- `consumer_contracts`
- `transfer_requests`

### `provider_assets` → EDC `edc_asset`
- **Primary mapping**:
  - `provider_assets.asset_id` → `edc_asset.asset_id`
  - `provider_assets.data_address` → `edc_asset.data_address` (JSON)
  - `provider_assets.name/description` → `edc_asset.properties` (JSON)
- **Required by EDC**:
  - `edc_asset.participant_context_id` must be set (see “schema isolation” below).

### `provider_policies` → EDC `edc_policydefinitions` + `edc_contract_definitions`
EDC does **not** model “policy row references asset_id” as a first-class relationship.

Instead:
- Store a policy under a policy id in `edc_policydefinitions`
- Link policies to assets via `edc_contract_definitions` using:
  - `assets_selector` (JSON) to select the asset(s)
  - `access_policy_id` and `contract_policy_id` referencing policy ids

So one “policy-for-asset” concept becomes:
- 1–2 rows in `edc_policydefinitions` (access + contract policy, if separated)
- 1 row in `edc_contract_definitions`

### `federated_catalog_nodes` → FC `edc_target_node_directory`
This is the closest 1:1 mapping:
- `node_id`/`name`/`target_url`/`supported_protocols` map directly to FC target nodes.

### `consumer_contracts` → EDC `edc_contract_negotiation` + `edc_contract_agreement`
EDC produces these records as part of the negotiation state machine:
- active negotiation: `edc_contract_negotiation`
- finalized agreement: `edc_contract_agreement`

Direct DB seeding is possible but **fragile** because:
- negotiation `state` is stored as an integer enum in DB
- nested JSON must match EDC’s internal serialization precisely

### `transfer_requests` → EDC `edc_transfer_process`
EDC does not store “transfer requests” separately; it stores a **transfer process** record that contains:
- `asset_id`
- `contract_id`
- `counter_party_address`
- `protocol`
- `data_destination` (JSON)
- and state machine fields

## 3) Recommended seeding strategy (robust): seed via Management APIs, not by hand-written SQL

EDC’s SQL tables contain JSON columns that must match EDC’s serializers.
To avoid “valid SQL but invalid runtime state”, the recommended approach is:

1. **Enable SQL store extensions** in Provider and Consumer runtime (asset, policy, contract-definition, negotiation, transfer, EDR index, lease, SQL core/bootstrapper, Postgres driver).
2. **Let EDC bootstrap its own schema** (via SQL bootstrapper) or apply schema SQL files once.
3. Seed domain objects via **EDC Management APIs** (assets/policies/contract definitions).
   - This writes correct JSON into `edc_asset`, `edc_policydefinitions`, `edc_contract_definitions`.
4. Create negotiations/transfers via **EDC workflows** (catalog request → negotiation → transfer).
   - This populates `edc_contract_negotiation`, `edc_contract_agreement`, `edc_transfer_process`, `edc_edr_entry`.
5. For Federated Catalog:
   - seed `edc_target_node_directory` using SQL (simple + stable), or enable a registry mechanism if you prefer.

## 4) Critical architecture choice: one database, multiple schemas (recommended)

If Provider and Consumer share the same Postgres database, avoid table/ID collisions by using **separate Postgres schemas**:

- `provider` schema: provider control-plane tables (edc_asset, edc_policydefinitions, …)
- `consumer` schema: consumer control-plane tables
- `fc` schema: federated catalog tables (edc_target_node_directory, optional cache)

In Postgres JDBC, this is typically done by setting `currentSchema` per datasource.

## 5) Why your current runnable jars matter

Your current `demo-edc-fc/*/lib/demo-connector.jar` appears to rely on **default in-memory stores**.
To truly persist into Postgres, the runtime must include the SQL store extensions on its classpath (and the Postgres driver),
so EDC can register SQL-backed implementations instead of the in-memory defaults.


