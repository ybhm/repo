#!/usr/bin/env bash
set -euo pipefail

# Shared environment for all demo scripts.
#
# Defaults intentionally reuse the existing working demo artifacts under:
#   ../demo-edc-fc
#
# Everything is overridable via environment variables (export before running scripts).

DEMO_ROOT="${DEMO_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
LEGACY_DEMO_ROOT="${LEGACY_DEMO_ROOT:-$(cd "$DEMO_ROOT/.." && pwd)/demo-edc-fc}"

RUNTIME_FC="${RUNTIME_FC:-$DEMO_ROOT/runtime/federated-catalog}"
RUNTIME_PROVIDER="${RUNTIME_PROVIDER:-$DEMO_ROOT/runtime/provider}"
RUNTIME_CONSUMER="${RUNTIME_CONSUMER:-$DEMO_ROOT/runtime/consumer}"

CFG_FC="${CFG_FC:-$RUNTIME_FC/config/federated-catalog.yaml}"
CFG_PROVIDER="${CFG_PROVIDER:-$RUNTIME_PROVIDER/config/provider-connector.yaml}"
CFG_CONSUMER="${CFG_CONSUMER:-$RUNTIME_CONSUMER/config/consumer-connector.yaml}"

# Artifacts.
#
# Default wiring:
# - Prefer the locally built SQL-enabled launcher jar from Connector-main (if present)
# - Fall back to the legacy demo jar
SQL_CONNECTOR_JAR_DEFAULT="$DEMO_ROOT/../Connector-main/launchers/demo-connector/build/libs/demo-connector.jar"
PROVIDER_JAR="${PROVIDER_JAR:-$SQL_CONNECTOR_JAR_DEFAULT}"
CONSUMER_JAR="${CONSUMER_JAR:-$SQL_CONNECTOR_JAR_DEFAULT}"

# Legacy fallbacks (if the SQL launcher jar is missing)
if [[ ! -f "$PROVIDER_JAR" ]]; then
  PROVIDER_JAR="$LEGACY_DEMO_ROOT/provider/lib/demo-connector.jar"
fi
if [[ ! -f "$CONSUMER_JAR" ]]; then
  CONSUMER_JAR="$LEGACY_DEMO_ROOT/consumer/lib/demo-connector.jar"
fi

# Federated Catalog.
#
# Can be either a fat-jar (-jar) or a BaseRuntime + classpath.
# Default assumes BaseRuntime usage with a "main jar" and additional libs in the same directory.
FC_JAR="${FC_JAR:-$LEGACY_DEMO_ROOT/federated-catalog/lib/fc-mocked.jar}"
FC_MAIN_CLASS="${FC_MAIN_CLASS:-org.eclipse.edc.boot.system.runtime.BaseRuntime}"
FC_CP_GLOB="${FC_CP_GLOB:-$LEGACY_DEMO_ROOT/federated-catalog/lib/*}"

# Optional: PostgreSQL JDBC driver for Federated Catalog (needed if FC is configured with Postgres datasource).
# We default to a common Gradle cache location if present; override as needed.
FC_PG_JDBC_JAR_DEFAULT="/Users/wanghaobo/.gradle/caches/modules-2/files-2.1/org.postgresql/postgresql/42.7.8/81b840fbfe0a6c0b7aa14c6bd4856108d36ed780/postgresql-42.7.8.jar"
FC_PG_JDBC_JAR="${FC_PG_JDBC_JAR:-$FC_PG_JDBC_JAR_DEFAULT}"
if [[ ! -f "$FC_PG_JDBC_JAR" ]]; then
  FC_PG_JDBC_JAR=""
fi

# PID + logs
PID_FC="${PID_FC:-$RUNTIME_FC/data/fc.pid}"
PID_PROVIDER="${PID_PROVIDER:-$RUNTIME_PROVIDER/data/provider.pid}"
PID_CONSUMER="${PID_CONSUMER:-$RUNTIME_CONSUMER/data/consumer.pid}"

LOG_FC="${LOG_FC:-$RUNTIME_FC/logs/federated-catalog.log}"
LOG_PROVIDER="${LOG_PROVIDER:-$RUNTIME_PROVIDER/logs/provider.log}"
LOG_CONSUMER="${LOG_CONSUMER:-$RUNTIME_CONSUMER/logs/consumer.log}"


