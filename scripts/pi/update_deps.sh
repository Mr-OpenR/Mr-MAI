#!/usr/bin/env bash
set -euo pipefail

ROOT="${HOME}/Mr-MAI"
cd "$ROOT"

echo '=== Installing system packages for Raspberry Pi ==='
sudo apt update
sudo apt install -y git python3-venv python3-pip build-essential cmake wget curl \
    libopenblas-dev libatlas-base-dev liblapack-dev

# Re‑use the common Linux installer
bash scripts/linux/update_deps.sh