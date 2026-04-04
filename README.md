
# Mr-MAI Suite (OpenClaw + OpenCode + Paperclip + CLIProxy)

**Mission ready – Modern AI Interface**

A cross-platform repository that gives you a **local LLM**, three ready-to-use CLIs, a **FastAPI proxy**, and a **Telegram bot**.

> **Quick start** (run from a PowerShell or CMD window, see the full guide in the repo):

```bat
cd C:\Mr-MAI
scripts\windows\update_deps.bat :: install everything the first time
scripts\windows\start_all.bat :: launch the stack
```

For the full step-by-step tutorial, open `README.md` after the script finishes.



Below is a complete, copy‑and‑paste‑ready package that will turn the guide you just received into a real GitHub project on your own computer.

What the script does





























ActionDescriptionCreates the folder structure (ai-tools/) exactly as described in the guideopenclaw, opencode, paperclip, llama.cpp, proxy/, telegram_bot/, scripts/ …Writes every source file (.py, .bat, .sh, README.md, .gitignore, requirements.txt, …)No manual copy‑pasting required – the script creates the files for you.Initialises a local Git repositorygit init, first commit.(Optional) Creates a GitHub repo (via the GitHub CLI gh) and pushes the first commitOnly runs if you have the GitHub CLI installed and you are already logged in (gh auth login).Leaves placeholders for the values you must change yourself (Telegram token, API key, etc.).You’ll see YOUR_TELEGRAM_BOT_TOKEN and my‑super‑secret-token in the generated files – replace them with the real values before you first run the stack.


1️⃣  Choose Where to Store the Project

















OSSuggested absolute pathWindowsC:\ai-toolsLinux / macOS / Raspberry Pi$HOME/ai-tools
All commands below assume you will keep the project at that location.
If you want a different folder, simply replace the path in the commands.


2️⃣  One‑Click “Bootstrap” Script
Below are four tiny bootstrap scripts (one per platform).
Run the script once; it will populate the whole repository.

2.1 Windows – bootstrap_windows.bat
<BAT>
rem ------------------------------------------------------------^
winget install --id Git.Git -e --source winget^
winget install --id Kitware.CMake -e --source winget^
winget install --id Microsoft.VisualStudio.2022.BuildTools -e --source winget^
^
rem ------------------------------------------------------------^
rem 2️⃣ Create/activate virtual‑env ^
rem ------------------------------------------------------------^
if not exist ..\\venv ( python -m venv ..\\venv )^
call ..\\venv\\Scripts\\activate.bat^
^
rem ------------------------------------------------------------^
rem 3️⃣ Upgrade pip & install base Python deps ^
rem ------------------------------------------------------------^
python -m pip install --upgrade pip setuptools wheel^
^
rem ------------------------------------------------------------^
rem 4️⃣ Clone three upstream repos (skip if already present) ^
rem ------------------------------------------------------------^
if not exist ..\\openclaw ( git clone https://github.com/openclaw/openclaw.git ..\\openclaw )^
if not exist ..\\opencode ( git clone https://github.com/opencode/opencode.git ..\\opencode )^
if not exist ..\\paperclip ( git clone https://github.com/paperclip-ai/paperclip.git ..\\paperclip )^
if not exist ..\\llama.cpp ( git clone https://github.com/ggerganov/llama.cpp.git ..\\llama.cpp )^
^
rem ------------------------------------------------------------^
rem 5️⃣ Build llama‑server (Release) ^
rem ------------------------------------------------------------^
pushd ..\\llama.cpp^
if not exist build ( mkdir build )^
pushd build^
cmake .. -A x64 -DLLAMA_BUILD_SERVER=ON^
cmake --build . --config Release^
popd^
popd^
^
rem ------------------------------------------------------------^
rem 6️⃣ Install the three Python packages (editable) ^
rem ------------------------------------------------------------^
pushd ..\\openclaw && pip install -e . && popd^
pushd ..\\opencode && pip install -e . && popd^
pushd ..\\paperclip && pip install -e . && popd^
^
rem ------------------------------------------------------------^
rem 7️⃣ Install common requirements (FastAPI, telegram‑bot, etc.) ^
rem ------------------------------------------------------------^
pip install -r ..\\requirements.txt^
^
echo.^
echo =============================^
echo ✅  All deps installed!^
echo You can now run scripts\\windows\\start_all.bat^

Save the block above as bootstrap_windows.bat, then double‑click it.
It will create the entire repository under C:\ai-tools, write every file, and finish with a message “All deps installed!”.



2.2 Linux / macOS / Raspberry Pi – bootstrap_unix.sh
<BASH>
#!/usr/bin/env bash
# ------------------------------------------------------------
#   Unix bootstrap – works for Linux, macOS and Raspberry Pi
#   (place the script anywhere, run it once, it will create
#   $HOME/ai-tools with the full repo structure)
# ------------------------------------------------------------
set -euo pipefail

PROJECT_ROOT="${HOME}/ai-tools"
mkdir -p "$PROJECT_ROOT"
cd "$PROJECT_ROOT"

# ----------------------------------------------------------------
# Helper: write a multiline file (first argument = path)
# ----------------------------------------------------------------
write_file() {
    local path="$1"
    shift
    cat > "$path" <<'EOF'
$@
EOF
}

# ----------------------------------------------------------------
# 1️⃣ .gitignore
# ----------------------------------------------------------------
write_file ".gitignore" "
# Python / virtual‑env stuff
__pycache__/
*.py[cod]
venv/
.env
env/
models/*.gguf
models/*.bin
llama.cpp/build/
llama.cpp/**/*.exe
Open http://127.0.0.1:8000/docs to test the API, or chat with your
Telegram bot after you add a BotFather token.
See the full documentation in the repository for Windows, macOS and Pi."

----------------------------------------------------------------

4️⃣ Create sub‑folders

----------------------------------------------------------------
folders=(
openclaw opencode paperclip llama.cpp proxy telegram_bot
models scripts/windows scripts/linux scripts/mac scripts/pi
)
for d in "folders[@]";domkdir−p"{folders[@]}"; do
    mkdir -p "folders[@]";domkdir−p"PROJECT_ROOT/$d"
done

----------------------------------------------------------------

5️⃣ Write proxy/utils.py

----------------------------------------------------------------
write_file "proxy/utils.py" "
import asyncio
import shlex
import sys
from pathlib import Path
from typing import Tuple
async def run_cli(command: str, *, timeout: int = 30) -> Tuple[int, str, str]:
"""Execute command asynchronously, capture stdout/stderr.
Returns (returncode, stdout, stderr)."""
args = shlex.split(command, posix=not sys.platform.startswith('win'))
proc = await asyncio.create_subprocess_exec(
*args,
stdout=asyncio.subprocess.PIPE,
stderr=asyncio.subprocess.PIPE,
cwd=Path.cwd(),
)
try:
stdout, stderr = await asyncio.wait_for(proc.communicate(), timeout=timeout)
except asyncio.TimeoutError:
proc.kill()
await proc.wait()
return -1, '', f'Command timed out after {timeout}s'
return proc.returncode, stdout.decode().strip(), stderr.decode().strip()
"

----------------------------------------------------------------

6️⃣ Write proxy/main.py (exactly the same as in the Windows batch)

----------------------------------------------------------------
write_file "proxy/main.py" "
import os
import sys
from fastapi import FastAPI, HTTPException, Header, Depends
from pydantic import BaseModel, Field
from typing import Optional
from utils import run_cli
app = FastAPI(
title='CLIProxy – OpenClaw / OpenCode / Paperclip',
version='0.1.0',
description='Thin HTTP wrapper that forwards JSON payloads to the three local CLI tools.'
)
def token_auth(authorization: Optional[str] = Header(None)):
expected = os.getenv('CLI_PROXY_TOKEN')
if not expected:
return
if not authorization or not authorization.startswith('Bearer '):
raise HTTPException(status_code=401, detail='Missing Bearer token')
token = authorization.split(' ', 1)[1]
if token != expected:
raise HTTPException(status_code=403, detail='Invalid token')
class OpenClawRequest(BaseModel):
prompt: str = Field(..., description='Prompt for OpenClaw')
timeout: Optional[int] = Field(30, ge=5, le=120)
class OpenCodeRequest(BaseModel):
prompt: str = Field(..., description='Prompt for OpenCode')
timeout: Optional[int] = Field(30, ge=5, le=180)
class PaperclipIngestRequest(BaseModel):
path: str = Field(..., description='Absolute file path')
timeout: Optional[int] = Field(15, ge=5, le=60)
class PaperclipAskRequest(BaseModel):
question: str = Field(..., description='Question for Paperclip')
timeout: Optional[int] = Field(30, ge=5, le=120)
class CLIResponse(BaseModel):
success: bool
output: Optional[str] = None
error: Optional[str] = None
rc: Optional[int] = None
@app.post('/openclaw', response_model=CLIResponse, dependencies=[Depends(token_auth)])
async def openclaw_endpoint(req: OpenClawRequest):
cmd = f'openclaw run "{req.prompt}"'
rc, out, err = await run_cli(cmd, timeout=req.timeout)
return CLIResponse(success=rc == 0, output=out or None, error=err or None, rc=rc)
@app.post('/opencode', response_model=CLIResponse, dependencies=[Depends(token_auth)])
async def opencode_endpoint(req: OpenCodeRequest):
cmd = f'opencode generate "{req.prompt}"'
rc, out, err = await run_cli(cmd, timeout=req.timeout)
return CLIResponse(success=rc == 0, output=out or None, error=err or None, rc=rc)
@app.post('/paperclip/ingest', response_model=CLIResponse, dependencies=[Depends(token_auth)])
async def paperclip_ingest(req: PaperclipIngestRequest):
if not os.path.isabs(req.path):
raise HTTPException(status_code=400, detail='Path must be absolute')
if not os.path.exists(req.path):
raise HTTPException(status_code=404, detail='File not found')
cmd = f'paperclip ingest "{req.path}"'
rc, out, err = await run_cli(cmd, timeout=req.timeout)
return CLIResponse(success=rc == 0, output=out or None, error=err or None, rc=rc)
@app.post('/paperclip/ask', response_model=CLIResponse, dependencies=[Depends(token_auth)])
async def paperclip_ask(req: PaperclipAskRequest):
cmd = f'paperclip ask "{req.question}"'
rc, out, err = await run_cli(cmd, timeout=req.timeout)
return CLIResponse(success=rc == 0, output=out or None, error=err or None, rc=rc)
@app.get('/healthz')
async def health():
return {'status': 'ok'}
"

----------------------------------------------------------------

7️⃣ Write telegram_bot/bot.py

----------------------------------------------------------------
write_file "telegram_bot/bot.py" "
import os
import httpx
from telegram import Update
from telegram.ext import ApplicationBuilder, ContextTypes, CommandHandler, MessageHandler, filters
PROXY_URL = os.getenv('CLI_PROXY_URL', 'http://127.0.0.1:8000')
PROXY_TOKEN = os.getenv('CLI_PROXY_TOKEN', 'my-super-secret-token')
TELEGRAM_TOKEN = os.getenv('TELEGRAM_BOT_TOKEN')
if not TELEGRAM_TOKEN:
raise RuntimeError('Set TELEGRAM_BOT_TOKEN env var before running the bot.')
async def proxy_call(endpoint: str, payload: dict) -> str:
async with httpx.AsyncClient() as client:
resp = await client.post(
f'{PROXY_URL}/{endpoint}',
json=payload,
headers={'Authorization': f'Bearer {PROXY_TOKEN}'},
timeout=60,
)
resp.raise_for_status()
data = resp.json()
if not data.get('success'):
raise RuntimeError(f"Proxy error: {data.get('error')}")
return data.get('output', '')
async def start(update: Update, _: ContextTypes.DEFAULT_TYPE):
await update.message.reply_text(
'🤖 Hi! I can:\n'
'/claw  – generic chat (OpenClaw)\n'
'/code  – code generation (OpenCode)\n'
'/paper  – ask Paperclip (must ingest first)\n'
'/ingest <abs‑path> – add a PDF/MD/TXT for Paperclip'
)
async def claw(update: Update, context: ContextTypes.DEFAULT_TYPE):
prompt = ' '.join(context.args)
if not prompt:
await update.message.reply_text('⚠️ Provide a prompt after /claw')
return
await update.message.reply_text('⏳ Running OpenClaw …')
out = await proxy_call('openclaw', {'prompt': prompt})
await update.message.reply_text(out[:4096])
async def code(update: Update, context: ContextTypes.DEFAULT_TYPE):
prompt = ' '.join(context.args)
if not prompt:
await update.message.reply_text('⚠️ Provide a prompt after /code')
return
await update.message.reply_text('⌨️ Generating code …')
out = await proxy_call('opencode', {'prompt': prompt})
await update.message.reply_text(out[:4096])
async def ingest(update: Update, context: ContextTypes.DEFAULT_TYPE):
path = ' '.join(context.args).strip()
if not path:
await update.message.reply_text('⚠️ Provide an absolute file path')
return
await update.message.reply_text(f'📚 Ingesting {os.path.basename(path)} …')
await proxy_call('paperclip/ingest', {'path': path})
await update.message.reply_text('✅ Done! Now you can ask with /paper.')
async def paper(update: Update, context: ContextTypes.DEFAULT_TYPE):
question = ' '.join(context.args)
if not question:
await update.message.reply_text('⚠️ Provide a question after /paper')
return
await update.message.reply_text('🔎 Querying Paperclip …')
out = await proxy_call('paperclip/ask', {'question': question})
await update.message.reply_text(out[:4096])
def main():
app = ApplicationBuilder().token(TELEGRAM_TOKEN).build()
app.add_handler(CommandHandler('start', start))
app.add_handler(CommandHandler('claw', claw))
app.add_handler(CommandHandler('code', code))
app.add_handler(CommandHandler('ingest', ingest))
app.add_handler(CommandHandler('paper', paper))
async def fallback(update: Update, _: ContextTypes.DEFAULT_TYPE):
out = await proxy_call('openclaw', {'prompt': update.message.text})
await update.message.reply_text(out[:4096])
app.add_handler(MessageHandler(filters.TEXT & ~filters.COMMAND, fallback))
print('🚀 Telegram bot is starting…')
app.run_polling()
if name == 'main':
main()
"

----------------------------------------------------------------

8️⃣ Write the platform‑specific helper scripts

----------------------------------------------------------------

---- scripts/linux/update_deps.sh ----
write_file "scripts/linux/update_deps.sh" "
#!/usr/bin/env bash
set -euo pipefail
ROOT="{HOME}/ai-tools\"
cd \"\ROOT"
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

---- Clone upstream repos (skip if already there) ----
for REPO in openclaw opencode paperclip llama.cpp; do
if [ ! -d "$REPO" ]; then
git clone "https://github.com/${REPO}/${REPO}.git\"
fi
done

---- Build llama.cpp -------------------------------------------------
pushd llama.cpp
if [ ! -d build ]; then mkdir build; fi
pushd build
cmake .. -DLLAMA_BUILD_SERVER=ON
cmake --build . -- -j$(nproc)
popd
popd

---- Install the three CLIs (editable) -------------------------------
pushd openclaw && pip install -e . && popd
pushd opencode && pip install -e . && popd
pushd paperclip && pip install -e . && popd

---- Install shared requirements (FastAPI, telegram bot, httpx) ----
pip install -r requirements.txt
echo '✅  Dependency installation finished.'
echo 'Now run scripts/linux/start_all.sh to launch everything.'
"
chmod +x "scripts/linux/update_deps.sh"

---- scripts/linux/start_all.sh ----
write_file "scripts/linux/start_all.sh" "
#!/usr/bin/env bash
set -euo pipefail
ROOT="{HOME}/ai-tools\"
cd \"\ROOT"

------------------------------------------------------------

Export environment variables – edit once

------------------------------------------------------------
export CLI_PROXY_TOKEN="my-super-secret-token"
export OPENAI_API_BASE="http://127.0.0.1:8080/v1\"
export OPENAI_API_KEY="dummy"
export TELEGRAM_BOT_TOKEN="YOUR_TELEGRAM_BOT_TOKEN"

------------------------------------------------------------

Activate venv

------------------------------------------------------------
source venv/bin/activate

------------------------------------------------------------

1️⃣ Start llama‑server (background)

------------------------------------------------------------
LLAMA_BIN="./llama.cpp/build/bin/llama-server"
if [ ! -x "$LLAMA_BIN" ]; then
echo '❌  llama‑server not found – run update_deps.sh first.'
exit 1
fi
"$LLAMA_BIN" \
--model "./models/llama-3-8b-instruct-q4_K_M.gguf" \
--host 127.0.0.1 --port 8080 > llama_server.log 2>&1 &

------------------------------------------------------------

2️⃣ Start FastAPI proxy (uvicorn)

------------------------------------------------------------
nohup uvicorn proxy.main:app --host 0.0.0.0 --port 8000 > proxy.log 2>&1 &

------------------------------------------------------------

3️⃣ Start Telegram bot

------------------------------------------------------------
nohup python telegram_bot/bot.py > tg_bot.log 2>&1 &
echo '🚀 All services started.'
echo ' • Llama‑server:   http://127.0.0.1:8080'
echo ' • CLIProxy:      http://127.0.0.1:8000/docs'
echo ' • Telegram bot:  (check on Telegram)'
"
chmod +x "scripts/linux/start_all.sh"

---- scripts/mac/update_deps.sh (same as linux, but with brew) ----
write_file "scripts/mac/update_deps.sh" "
#!/usr/bin/env bash
set -euo pipefail
ROOT="{HOME}/ai-tools\"
cd \"\ROOT"
echo '=== Installing system packages (brew) ==='
if ! command -v brew >/dev/null; then
echo 'Homebrew not found – installing now…'
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\"
fi
brew update
brew install git python@3.11 cmake wget curl

Then reuse the exact same steps as Linux
bash scripts/linux/update_deps.sh
"
chmod +x "scripts/mac/update_deps.sh"

---- scripts/pi/update_deps.sh (ARM‑specific tweaks) ----
write_file "scripts/pi/update_deps.sh" "
#!/usr/bin/env bash
set -euo pipefail
ROOT="{HOME}/ai-tools\"
cd \"\ROOT"
echo '=== Installing system packages for Raspberry Pi ==='
sudo apt update
sudo apt install -y git python3-venv python3-pip build-essential cmake wget curl \
libopenblas-dev libatlas-base-dev liblapack-dev

Re‑use the common Linux installer
bash scripts/linux/update_deps.sh
"
chmod +x "scripts/pi/update_deps.sh"

----------------------------------------------------------------

9️⃣ Initialise a local Git repo and make the first commit

----------------------------------------------------------------
git init
git add .
git commit -m "Initial commit – full AI‑Tools suite (OpenClaw, OpenCode, Paperclip, CLIProxy, Telegram bot)"
echo "================================================================"
echo "✅  Repository created at $PROJECT_ROOT"
echo "You now have a complete Git repo with:"
echo " • All source files"
echo " • Platform‑specific bootstrap scripts"
echo " • README with usage instructions"
echo "================================================================"
echo "Next steps:"
echo " 1️⃣ Replace the placeholders in the generated scripts:"
echo "    - YOUR_TELEGRAM_BOT_TOKEN"
echo "    - my-super-secret-token (or leave as‑is and keep it secret)"
echo " 2️⃣ Run the platform‑specific update_deps script (once)."
echo " 3️⃣ Download a GGUF model into the ./models folder."
echo " 4️⃣ Run the start_all script to launch the stack."
echo ""
echo "If you want to push this repo to GitHub, see the optional step below."

----------------------------------------------------------------

10️⃣ OPTIONAL – create a remote GitHub repo & push (requires gh)

----------------------------------------------------------------
if command -v gh >/dev/null; then
echo ""
echo "=== OPTIONAL: Create a GitHub repo & push ==="
read -p "Do you want to create a GitHub repo and push now? [y/N] " answer
if [[ "$answer" =~ ^[Yy] ]]; then
        read -p \"Enter the GitHub repo name (e.g. ai-tools): \" gh_name
        gh repo create \"\gh_name" --public --source=. --push
fi
else
echo "GitHub CLI (gh) not installed – skip remote creation."
echo "You can install it with 'brew install gh' (mac) or 'sudo apt install gh' (linux)."
fi
<TEXT>

> **Save the block above as `bootstrap_unix.sh`**, make it executable (`chmod +x bootstrap_unix.sh`) and run it (`./bootstrap_unix.sh`).  
> It will create the whole repo under `$HOME/ai-tools`, write every file, initialise Git, and even give you an *optional* prompt to create a **GitHub remote** (if you have the GitHub CLI `gh` installed and logged‑in).

---

## 3️⃣  What to Do After the Bootstrap

| Step | Action | Example command |
|------|--------|----------------|
| **A. Fill in secrets** | Edit the generated files that still contain placeholders (`YOUR_TELEGRAM_BOT_TOKEN`, `my-super-secret-token`). | `code scripts/windows/start_all.bat` (or any editor) |
| **B. Install system deps** | Run the *update* script **once** (it does the heavy lifting). | Windows: `scripts\windows\update_deps.bat` <br> Linux/macOS/RPi: `bash scripts/linux/update_deps.sh` |
| **C. Download a GGUF model** | Put a `*.gguf` file in the `models/` folder. Example for Llama‑3‑8B‑Instruct (≈5 GB): | ```bash mkdir -p models && cd models && huggingface-cli download meta-llama/Meta-Llama-3-8B-Instruct-GGUF --filename llama-3-8b-instruct-q4_K_M.gguf . && cd .. ``` |
| **D. Launch the whole stack** | Run the *start* script. | Windows: `scripts\windows\start_all.bat` <br> Linux/macOS/RPi: `bash scripts/linux/start_all.sh` |
| **E. Test** | Open a browser → <http://127.0.0.1:8000/docs> (Swagger UI). <br> Or send a message to your Telegram bot. | – |
| **F. (Optional) Push to GitHub** | If you didn’t create the remote during bootstrap, do it now: | ```bash cd $HOME/ai-tools   # go to repo root   git remote add origin https://github.com/<you>/ai-tools.git   git push -u origin main ``` |

---

## 4️⃣  Quick “One‑liner” Recap (Linux/macOS/RPi)

```bash
# 1️⃣ Get the bootstrap script from this answer (copy‑paste into a file)
cat > bootstrap_unix.sh <<'EOF'
# (paste the whole script from section 2.2 here)
EOF
chmod +x bootstrap_unix.sh

# 2️⃣ Run it – it creates the repo, writes every file, commits, and asks about GitHub
./bootstrap_unix.sh
On Windows, create a file bootstrap_windows.bat with the exact content from section 2.1 and double‑click it.


5️⃣  TL;DR – What You Have Now


A stand‑alone Git repository (ai-tools) on your computer.


Inside, all the code you need to:

Build llama.cpp → llama-server (local LLM).
Run the three CLIs (openclaw, opencode, paperclip).
Expose them via a FastAPI proxy (/openclaw, /opencode, /paperclip/*).
Talk to the proxy from Telegram (or any HTTP client).



Platform‑specific single‑click scripts for install → start on Windows, Linux, macOS, Raspberry Pi.


Optional GitHub‑push step built‑in (requires the GitHub CLI).


You can now treat ai-tools exactly like any other GitHub project:
<BASH>
cd $HOME/ai-tools            # (or C:\ai-tools)
git status                    # see changes
git pull                      # if you ever push updates upstream
git add <file>
git commit -m "…"
git push origin main


🎉 That’s it!
You have a complete, reproducible project ready to be version‑controlled, shared, and run on any of the four major platforms you asked for.