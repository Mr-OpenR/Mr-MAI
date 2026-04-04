@echo off
setlocal EnableDelayedExpansion

rem ------------------------------------------------------------
rem 1️⃣ Install system prerequisites (winget) 
rem ------------------------------------------------------------
winget install --id Git.Git -e --source winget
winget install --id Kitware.CMake -e --source winget
winget install --id Microsoft.VisualStudio.2022.BuildTools -e --source winget

rem ------------------------------------------------------------
rem 2️⃣ Create/activate virtual‑env 
rem ------------------------------------------------------------
if not exist ..\venv ( python -m venv ..\venv )
call ..\venv\Scripts\activate.bat

rem ------------------------------------------------------------
rem 3️⃣ Upgrade pip & install base Python deps 
rem ------------------------------------------------------------
python -m pip install --upgrade pip setuptools wheel

rem ------------------------------------------------------------
rem 4️⃣ Clone three upstream repos (skip if already present) 
rem ------------------------------------------------------------
if not exist ..\openclaw ( git clone https://github.com/openclaw/openclaw.git ..\openclaw )
if not exist ..\opencode ( git clone https://github.com/opencode/opencode.git ..\opencode )
if not exist ..\paperclip ( git clone https://github.com/paperclip-ai/paperclip.git ..\paperclip )
if not exist ..\llama.cpp ( git clone https://github.com/ggerganov/llama.cpp.git ..\llama.cpp )

rem ------------------------------------------------------------
rem 5️⃣ Build llama‑server (Release) 
rem ------------------------------------------------------------
pushd ..\llama.cpp
if not exist build ( mkdir build )
pushd build
cmake .. -A x64 -DLLAMA_BUILD_SERVER=ON
cmake --build . --config Release
popd
popd

rem ------------------------------------------------------------
rem 6️⃣ Install the three Python packages (editable) 
rem ------------------------------------------------------------
pushd ..\openclaw && pip install -e . && popd
pushd ..\opencode && pip install -e . && popd
pushd ..\paperclip && pip install -e . && popd

rem ------------------------------------------------------------
rem 7️⃣ Install common requirements (FastAPI, telegram‑bot, etc.) 
rem ------------------------------------------------------------
pip install -r ..\requirements.txt

echo.
echo =============================
echo ✅ All deps installed!
echo You can now run scripts\windows\start_all.bat