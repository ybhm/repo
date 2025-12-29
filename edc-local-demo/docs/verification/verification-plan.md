# Verification plan (HTTP-only)

This document describes how to verify the demo is working using HTTP APIs only.
It intentionally does **not** include concrete curl commands yet.

## 1) Health checks (ports + minimal HTTP probes)

### Ports (listener checks)
- Verify these TCP ports are listening:
  - Federated Catalog: **8181**
  - Provider: **9191 / 9192 / 9193**
  - Consumer: **9291 / 9292 / 9293**

If a port is not listening:
- Check the corresponding log file under `edc-local-demo/runtime/*/logs/`.

### Provider DSP well-known (protocol)
- **Endpoint**: `http://localhost:9193/protocol/.well-known/dspace-version`
- **Success**: HTTP 200 and a body describing supported DSP versions.

### Consumer DSP well-known (protocol)
- **Endpoint**: `http://localhost:9293/protocol/.well-known/dspace-version`
- **Success**: HTTP 200 and a body describing supported DSP versions.

### Federated Catalog query (functional health)
- **Endpoint**: `http://localhost:8181/api/catalog/v1alpha/catalog/query`
- **Method**: POST
- **Body**: a minimal JSON-LD QuerySpec (required by FC JSON-LD interceptor)
- **Success**: HTTP 200 and a (possibly empty) catalog response.

## 2) Federated Catalog availability (functional)

1. Confirm FC is reachable by calling the query endpoint:
   - `POST http://localhost:8181/api/catalog/v1alpha/catalog/query`
   - **Success**: HTTP 200 with a catalog response (may be empty before provider is seeded).
2. After the provider has at least one offering, query FC again.
   - **Success**: aggregated response includes entries from the provider participant.

## 3) Asset registration on Provider

1. Register a test asset via Provider management API.
   - **Success**: HTTP 200/201/204; response includes an asset identifier (or equivalent reference).
2. Create the minimal policy + contract definition required to expose an offering for that asset.
   - **Success**: HTTP 200/201/204 per operation.
3. Query Provider catalog (protocol-facing).
   - **Success**: HTTP 200 and the offering is present.

## 4) Catalog discovery on Consumer

1. Initiate catalog discovery (target FC or Provider directly, depending on the configured path).
   - **Success**: HTTP 200/202; if async, response includes a request/job id.
2. Retrieve/poll the catalog result.
   - **Success**: response includes the Provider offering created earlier.
3. (Optional) Initiate contract negotiation for the offering and poll to a terminal agreed/finalized state.
   - **Success**: negotiation id returned; state reaches a successful terminal value.

## 5) Common failure symptoms & diagnosis hints

- Connection refused/timeout: process not running, wrong port, wrong bind address.
- Health OK but catalogs empty: provider not seeded, FC not configured with provider, or wrong endpoint mapping.
- Provider management accepts asset but catalog is empty: offering linkage missing (policy/contract definition).
- Consumer discovery empty: participants registry mismatch or querying wrong target.
- Async requests never complete: peer unreachable or internal exception; correlate timestamps with component logs.


