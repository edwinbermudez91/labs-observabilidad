#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

python3 -m venv .venv
export PATH="$PWD/.venv/bin:$PATH"
python3 -m pip install -r requirements.txt >&2
export OTEL_EXPORTER_OTLP_ENDPOINT=http://127.0.0.1:14318
export OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf
export OTEL_METRICS_EXPORTER=none OTEL_LOGS_EXPORTER=none
OTEL_SERVICE_NAME=lab15-python opentelemetry-instrument python - <<'PYTHON'
import requests
from opentelemetry import trace

with trace.get_tracer("lab15").start_as_current_span("cliente-pagos") as span:
    response = requests.get("http://127.0.0.1:18015/", timeout=10)
    response.raise_for_status()
    if response.status_code != 204:
        raise SystemExit(f"HTTP inesperado: {response.status_code}")
    print(f"trace_id={span.get_span_context().trace_id:032x}")
PYTHON
