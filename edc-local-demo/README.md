# edc-local-demo

Minimal, reproducible **local** Eclipse EDC demo scaffold:

- Federated Catalog
- Provider connector
- Consumer connector

## Repository layout

- `artifacts/`: place runnable jars (or symlink them in)
- `runtime/`: per-component runtime home (configs, logs, pid/state)
- `scripts/`: start/stop/reset/status helpers
- `docs/`: architecture + verification plan
- `examples/`: request payload placeholders (to be filled later)

## Quick start (after artifacts + configs are filled)

- Start all: `./edc-local-demo/scripts/start/start-all.sh`
- Stop all: `./edc-local-demo/scripts/stop/stop-all.sh`
- Reset ephemeral state: `./edc-local-demo/scripts/reset/reset-all.sh`


