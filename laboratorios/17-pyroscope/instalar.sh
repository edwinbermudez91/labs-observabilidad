#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

docker run --rm -d --name lab17-pyroscope -p 127.0.0.1:14040:4040 grafana/pyroscope:1.14.0
python3 -m venv .venv
.venv/bin/python -m pip install pyroscope-io
