#!/bin/bash
set -Eeuo pipefail

umask 077
mkdir -p secrets

python3 - <<'PY'
import secrets
from pathlib import Path

Path("secrets/db-password").write_text(secrets.token_hex(32))
Path("secrets/rabbitmq-password").write_text(secrets.token_hex(32))
PY

echo "Two strong passwords generated locally."
echo "Do not commit or upload the secrets directory."
