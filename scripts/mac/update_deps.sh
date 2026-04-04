#!/usr/bin/env bash
set -euo pipefail

ROOT="${HOME}/Mr-MAI"
cd "$ROOT"

echo '=== Installing system packages (brew) ==='
if ! command -v brew >/dev/null; then
    echo 'Homebrew not found – installing now…'
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

brew update
brew install git python@3.11 cmake wget curl

# Then reuse the exact same steps as Linux
bash scripts/linux/update_deps.sh