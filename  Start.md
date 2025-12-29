### Prerequisites

- **Java** (for EDC runtimes)
- **PostgreSQL running** on `localhost:5432` with database **`demoDB_EDC`**
- Tools: `curl`, `lsof`, `psql`, `python3`

### 1) Set environment variables (Postgres)

```bash
cd /Users/wanghaobo/Develop_Test/Connector/Demo
export PGHOST=localhost PGPORT=5432 PGDATABASE=demoDB_EDC PGUSER=wanghaobo PGPASSWORD='123456'
```

### 2) Initialize schemas (one-time / idempotent)

```bash
# EDC SQL schemas (provider/consumer/fc)
bash edc-local-demo/scripts/db/init-edc-postgres-schemas.sh

# Platform governance/audit schema
bash edc-local-demo/scripts/db/init-platform-audit-schema.sh
```

### 3) Seed Federated Catalog crawl targets (recommended)

```bash
bash edc-local-demo/scripts/db/seed-fc-target-node-directory.sh
```

### 4) Start all runtimes (Provider → FC → Consumer)

```bash
bash edc-local-demo/scripts/start/start-all.sh
```

### 5) Check status / health

```bash
bash edc-local-demo/scripts/health/status.sh
```

### 6) (Optional) Start the frontend

```bash
cd frontend
npm install
npm run dev
```

Then open: `http://localhost:3000`

### Stop

```bash
bash edc-local-demo/scripts/stop/stop-all.sh
```
