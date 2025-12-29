# Enabling real EDC persistence in Postgres (provider/consumer/fc)

You have already created the **actual EDC tables** in `demoDB_EDC` under three Postgres schemas:

- `provider` (control-plane tables)
- `consumer` (control-plane tables)
- `fc` (federated catalog target-node directory)

This doc explains what must change so the **running EDC runtimes actually use those tables**.

## 1) Current status: your runnable connector jars use in-memory stores

The existing demo connector jars:

- `demo-edc-fc/provider/lib/demo-connector.jar`
- `demo-edc-fc/consumer/lib/demo-connector.jar`

do **not** include the SQL store extensions (e.g., `SqlAssetIndexServiceExtension`, `SqlPolicyStoreExtension`, etc.).
That means the runtime falls back to the **default in-memory** implementations.

## 2) What must be present on the runtime classpath

To use Postgres persistence, the runtime must include:

- **SQL infrastructure**
  - transaction + datasource registry + SQL core + schema bootstrapper
  - Postgres JDBC driver
- **Control-plane SQL store extensions** (provider + consumer)
  - asset index SQL store
  - policy definition SQL store
  - contract definition SQL store
  - contract negotiation SQL store
  - transfer process SQL store
  - participant context SQL store (+ optional participant context config store)
  - EDR index SQL store (optional but recommended)
- **Federated Catalog SQL store extension** (fc)
  - target-node-directory-sql
  - (optional) federated-catalog-cache-sql if you want DB-backed cached catalogs

This repo contains a convenience BOM that aggregates many of these:
`Connector-main/dist/bom/controlplane-feature-sql-bom` (for control plane).

## 3) Minimal configuration keys (once SQL extensions are present)

### Datasource (Postgres)
All SQL store extensions use a datasource name (default is usually `default`) that is resolved via:

- `edc.datasource.default.url`
- `edc.datasource.default.user`
- `edc.datasource.default.password`
- `edc.datasource.default.driverClassName` (Postgres driver)

To isolate provider vs consumer tables inside the same DB, use **separate schemas** via JDBC `currentSchema`:

- Provider: `...;currentSchema=provider`
- Consumer: `...;currentSchema=consumer`
- FC: `...;currentSchema=fc`

### Store → datasource mapping (control-plane)
Each SQL store extension has a setting key to select which datasource to use. Examples:

- asset index: `edc.sql.store.asset.datasource`
- policy store: `edc.sql.store.policy.datasource`
- contract definition store: `edc.sql.store.contractdefinition.datasource`
- contract negotiation store: `edc.sql.store.contractnegotiation.datasource`
- transfer process store: `edc.sql.store.transferprocess.datasource`
- participant context store: `edc.sql.store.participantcontext.datasource`
- participant context config store: `edc.sql.store.participantcontextconfig.datasource`

If you keep the default datasource name, set these to `default`.

### Federated Catalog
FC target node directory SQL store expects:

- `edc.sql.store.targetnodedirectory.datasource` (set to `default`)

## 4) Recommended seeding flow (once SQL stores are enabled)

Avoid direct inserts into EDC’s JSON-heavy tables for negotiations/transfers.
Instead:

1. Seed FC nodes (stable) into `fc.edc_target_node_directory` via SQL.
2. Seed provider assets/policies/contract definitions via Provider **Management APIs**.
   - Populates `provider.edc_asset`, `provider.edc_policydefinitions`, `provider.edc_contract_definitions`
3. Drive negotiation and transfer via Consumer (catalog request → negotiation → transfer).
   - Populates `consumer.edc_contract_negotiation`, `consumer.edc_contract_agreement`, `consumer.edc_transfer_process`, `consumer.edc_edr_entry`

## 5) Next step to proceed in this repo

We need to produce (or obtain) runnable Provider/Consumer artifacts that include the SQL store extensions.
Once you confirm whether you want to **build local SQL-enabled runtimes** from `Connector-main` (Gradle),
I can wire `edc-local-demo/scripts/env/env.sh` to those new jars and update the connector configs to point to Postgres.


