@echo off
setlocal EnableDelayedExpansion

rem ------------------------------------------------------------
rem Windows – launch the full AI‑Tools stack
rem ------------------------------------------------------------
set "ROOT=%~dp0.."

rem ------------------------------------------------------------
rem Export environment variables – edit once
rem ------------------------------------------------------------
set "CLI_PROXY_TOKEN=my-super-secret-token"
set "OPENAI_API_BASE=http://127.0.0.1:8080/v1"
set "OPENAI_API_KEY=dummy"
set "TELEGRAM_BOT_TOKEN=YOUR_TELEGRAM_BOT_TOKEN"

rem ------------------------------------------------------------
rem Activate venv
rem ------------------------------------------------------------
call "%ROOT%\venv\Scripts\activate.bat"

rem ------------------------------------------------------------
rem 1️⃣ Start llama‑server (background)
rem ------------------------------------------------------------
set "LLAMA_BIN=%ROOT%\llama.cpp\build\bin\Release\llama-server.exe"
if not exist "%LLAMA_BIN%" (
    echo ❌ llama‑server not found – run update_deps.bat first.
    exit /b 1
)
start /B "" "%LLAMA_BIN%" --model "%ROOT%\models\llama-3-8b-instruct-q4_K_M.gguf" --host 127.0.0.1 --port 8080 > "%ROOT%\llama_server.log" 2>&1

rem ------------------------------------------------------------
rem 2️⃣ Start FastAPI proxy (uvicorn)
rem ------------------------------------------------------------
start /B "" python -m uvicorn proxy.main:app --host 0.0.0.0 --port 8000 --app-dir "%ROOT%\proxy" > "%ROOT%\proxy.log" 2>&1

rem ------------------------------------------------------------
rem 3️⃣ Start Telegram bot
rem ------------------------------------------------------------
start /B "" python "%ROOT%\telegram_bot\bot.py" > "%ROOT%\tg_bot.log" 2>&1

echo 🚀 All services started.
echo • Llama‑server: http://127.0.0.1:8080
echo • CLIProxy: http://127.0.0.1:8000/docs
echo • Telegram bot: (check on Telegram)