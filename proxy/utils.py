import asyncio
import shlex
import sys
from pathlib import Path
from typing import Tuple

async def run_cli(command: str, *, timeout: int = 30) -> Tuple[int, str, str]:
    """
    Execute *command* asynchronously, capture stdout/stderr.
    Returns (returncode, stdout, stderr).
    """
    args = shlex.split(command, posix=not sys.platform.startswith("win"))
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
        return -1, "", f"Command timed out after {timeout}s"
    return proc.returncode, stdout.decode().strip(), stderr.decode().strip()