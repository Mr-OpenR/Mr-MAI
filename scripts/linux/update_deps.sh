#!/usr/bin/env bash
set -euo pipefail

ROOT="${HOME}/Mr-MAI"
cd "$ROOT"

echo '=== Installing system packages (apt) ==='
sudo apt update
sudo apt install -y git python3-venv python3-pip build-essential cmake wget curl

echo '=== Creating virtual environment ==='
if [ ! -d venv ]; then
    python3 -m venv venv
fi
source venv/bin/activate

echo '=== Upgrading pip & installing core Python deps ==='
python -m pip install --upgrade pip setuptools wheel

# ---- Clone upstream repos (skip if already there) ----
for REPO in openclaw opencode paperclip llama.cpp; do
    if [ ! -d "$REPO" ]; then
        git clone "https://github.com/${REPO}/${REPO}.git"
    fi
done

# ---- Build llama.cpp -------------------------------------------------
pushd llama.cpp
if [ ! -d build ]; then
    mkdir build;
fi
pushd build
cmake .. -DLLAMA_BUILD_SERVER=ON
cmake --build . -- -j$(nproc)
popd
popd

# ---- Install the three CLIs (editable) -------------------------------
pushd openclaw && pip install -e . && popd
pushd opencode && pip install -e . && popd
pushd paperclip && pip install -e . && popd

# ---- Install shared requirements (FastAPI, telegram bot, httpx) ----
pip install -r requirements.txt

echo '✅ Dependency installation finished.'
echo 'Now run scripts/linux/start_all.sh to launch everything.'