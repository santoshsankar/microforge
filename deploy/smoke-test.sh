#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

docker compose up -d --build
sleep 5
docker compose ps
docker compose logs -n 50 microforge
docker compose logs -n 50 adapter
docker compose logs -n 50 openclaw
