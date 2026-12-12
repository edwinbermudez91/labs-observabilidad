#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

OTEL_SERVICE_NAME=lab15-java OTEL_METRICS_EXPORTER=none OTEL_LOGS_EXPORTER=none \
OTEL_EXPORTER_OTLP_ENDPOINT=http://127.0.0.1:14318 OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf \
java "-javaagent:${OTEL_JAVA_AGENT:?Indica la ruta absoluta del agente Java}" Lab15.java
