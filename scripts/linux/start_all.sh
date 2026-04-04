#!/usr/bin/env bash
set -euo pipefail

ROOT="${HOME}/Mr-MAI"
cd "$ROOT"

# ------------------------------------------------------------
# Export environment variables – edit once
# ------------------------------------------------------------
export CLI_PROXY_TOKEN="my-super-secret-token"
export OPENAI_API_BASE="http://127.0.0.1:8080/v1"
export OPENAI_API_KEY="dummy"
export TELEGRAM_BOT_TOKEN="YOUR_TELEGRAM_BOT_TOKEN"

# ------------------------------------------------------------
# Activate venv
# ------------------------------------------------------------
source venv/bin/activate

# ------------------------------------------------------------
# 1️⃣ Start llama‑server (background)
# ------------------------------------------------------------
LLAMA_BIN="./llama.cpp/build/bin/llama-server"
if [ ! -x "$LLAMA_BIN" ]; then
    echo '❌ llama‑server not found – run update_deps.sh first.'
    exit 1
fi

"$LLAMA_BIN" \
    --model "./models/llama-3-8b-instruct-q4_K_M.gguf" \
    --host 127.0.0.1 --port 8080 > llama_server.log 2>&1 &

# ------------------------------------------------------------
# 2️⃣ Start FastAPI proxy (uvicorn)
# ------------------------------------------------------------
nohup uvicorn proxy.main:app --host 0.0.0.0 --port 8000 > proxy.log 2>&1 &

# ------------------------------------------------------------
# 3️⃣ Start Telegram bot
# ------------------------------------------------------------
nohup python telegram_bot/bot.py > tg_bot.log 2>&1 &

echo '🚀 All services started.'
echo ' • Llama‑server: http://127.0.0.1:8080'
echo ' • CLIProxy: http://127.0.0.1:8000/docs'
echo ' • Telegram bot: (check on Telegram)'