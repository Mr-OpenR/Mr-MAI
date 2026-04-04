import os
import sys
from fastapi import FastAPI, HTTPException, Header, Depends
from pydantic import BaseModel, Field
from typing import Optional
from utils import run_cli

app = FastAPI(
    title="CLIProxy – OpenClaw / OpenCode / Paperclip",
    version="0.1.0",
    description="Thin HTTP wrapper that forwards JSON payloads to the three local CLI tools."
)

def token_auth(authorization: Optional[str] = Header(None)):
    expected = os.getenv("CLI_PROXY_TOKEN")
    if not expected:
        return
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Missing Bearer token")
    token = authorization.split(" ", 1)[1]
    if token != expected:
        raise HTTPException(status_code=403, detail="Invalid token")

class OpenClawRequest(BaseModel):
    prompt: str = Field(..., description="Prompt for OpenClaw")
    timeout: Optional[int] = Field(30, ge=5, le=120)

class OpenCodeRequest(BaseModel):
    prompt: str = Field(..., description="Prompt for OpenCode")
    timeout: Optional[int] = Field(30, ge=5, le=180)

class PaperclipIngestRequest(BaseModel):
    path: str = Field(..., description="Absolute file path")
    timeout: Optional[int] = Field(15, ge=5, le=60)

class PaperclipAskRequest(BaseModel):
    question: str = Field(..., description="Question for Paperclip")
    timeout: Optional[int] = Field(30, ge=5, le=120)

class CLIResponse(BaseModel):
    success: bool
    output: Optional[str] = None
    error: Optional[str] = None
    rc: Optional[int] = None

@app.post("/openclaw", response_model=CLIResponse, dependencies=[Depends(token_auth)])
async def openclaw_endpoint(req: OpenClawRequest):
    cmd = f'openclaw run "{req.prompt}"'
    rc, out, err = await run_cli(cmd, timeout=req.timeout)
    return CLIResponse(success=rc == 0, output=out or None, error=err or None, rc=rc)

@app.post("/opencode", response_model=CLIResponse, dependencies=[Depends(token_auth)])
async def opencode_endpoint(req: OpenCodeRequest):
    cmd = f'opencode generate "{req.prompt}"'
    rc, out, err = await run_cli(cmd, timeout=req.timeout)
    return CLIResponse(success=rc == 0, output=out or None, error=err or None, rc=rc)

@app.post("/paperclip/ingest", response_model=CLIResponse, dependencies=[Depends(token_auth)])
async def paperclip_ingest(req: PaperclipIngestRequest):
    if not os.path.isabs(req.path):
        raise HTTPException(status_code=400, detail="Path must be absolute")
    if not os.path.exists(req.path):
        raise HTTPException(status_code=404, detail="File not found")
    cmd = f'paperclip ingest "{req.path}"'
    rc, out, err = await run_cli(cmd, timeout=req.timeout)
    return CLIResponse(success=rc == 0, output=out or None, error=err or None, rc=rc)

@app.post("/paperclip/ask", response_model=CLIResponse, dependencies=[Depends(token_auth)])
async def paperclip_ask(req: PaperclipAskRequest):
    cmd = f'paperclip ask "{req.question}"'
    rc, out, err = await run_cli(cmd, timeout=req.timeout)
    return CLIResponse(success=rc == 0, output=out or None, error=err or None, rc=rc)

@app.get("/healthz")
async def health():
    return {"status": "ok"}