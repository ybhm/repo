# Artifacts

Place (or symlink) runnable artifacts here.

Expected structure:

- `artifacts/provider-connector/`
  - `lib/`
    - provider runtime jar (fat jar)
- `artifacts/consumer-connector/`
  - `lib/`
    - consumer runtime jar (fat jar)
- `artifacts/federated-catalog/`
  - `lib/`
    - federated catalog runtime jar
    - any additional required libs used on the classpath

Scripts under `edc-local-demo/scripts/` will fail fast with a clear message if required jars are missing.


