#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

curl --fail 'http://127.0.0.1:19003/allocation/compute?window=60m&aggregate=namespace'
