## Local EDC Federated Catalog Demo

This demo runs three local JVM processes (no Docker):
- Federated Catalog (FCC Query API): `8181`
- Provider connector: `9191/9192/9193`
- Consumer connector: `9291/9292/9293`

### Prerequisites
- Java available on PATH
- `curl` and `lsof` available

### Start

```bash
cd /Users/wanghaobo/Develop_Test/Connector/Demo
./demo-edc-fc/scripts/start-all.sh
```

### Bootstrap provider resources

```bash
./demo-edc-fc/scripts/bootstrap-provider.sh
```

### Verify Federated Catalog discovery

```bash
./demo-edc-fc/scripts/verify.sh
```

Manual query (flattened):

```bash
curl -sS -X POST 'http://localhost:8181/api/catalog/v1alpha/catalog/query?flatten=true' \
  -H 'Content-Type: application/json' \
  -d '{}'
```

### Stop

```bash
./demo-edc-fc/scripts/stop-all.sh
```

### Logs
- `demo-edc-fc/provider/logs/provider.log`
- `demo-edc-fc/consumer/logs/consumer.log`
- `demo-edc-fc/federated-catalog/logs/fc.log`
