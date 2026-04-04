import os
import httpx
from telegram import Update
from telegram.ext import (ApplicationBuilder, ContextTypes, CommandHandler, MessageHandler, filters)

PROXY_URL = os.getenv("CLI_PROXY_URL", "http://127.0.0.1:8000")
PROXY_TOKEN = os.getenv("CLI_PROXY_TOKEN", "my-super-secret-token")
TELEGRAM_TOKEN = os.getenv("TELEGRAM_BOT_TOKEN")
if not TELEGRAM_TOKEN:
    raise RuntimeError("Set TELEGRAM_BOT_TOKEN env var before running the bot.")

async def proxy_call(endpoint: str, payload: dict) -> str:
    async with httpx.AsyncClient() as client:
        resp = await client.post(
            f"{PROXY_URL}/{endpoint}",
            json=payload,
            headers={"Authorization": f"Bearer {PROXY_TOKEN}"},
            timeout=60,
        )
        resp.raise_for_status()
        data = resp.json()
        if not data.get("success"):
            raise RuntimeError(f"Proxy error: {data.get('error')}")
        return data.get("output", "")

async def start(update: Update, _: ContextTypes.DEFAULT_TYPE):
    await update.message.reply_text(
        "🤖 Hi! I can:\n"
        "/claw <prompt> – generic chat (OpenClaw)\n"
        "/code <prompt> – code generation (OpenCode)\n"
        "/paper <question> – ask Paperclip (must ingest first)\n"
        "/ingest <abs‑path> – add a PDF/MD/TXT for Paperclip"
    )

async def claw(update: Update, context: ContextTypes.DEFAULT_TYPE):
    prompt = " ".join(context.args)
    if not prompt:
        await update.message.reply_text("⚠️ Provide a prompt after /claw")
        return
    await update.message.reply_text("⏳ Running OpenClaw …")
    out = await proxy_call("openclaw", {"prompt": prompt})
    await update.message.reply_text(out[:4096])

async def code(update: Update, context: ContextTypes.DEFAULT_TYPE):
    prompt = " ".join(context.args)
    if not prompt:
        await update.message.reply_text("⚠️ Provide a prompt after /code")
        return
    await update.message.reply_text("⌨️ Generating code …")
    out = await proxy_call("opencode", {"prompt": prompt})
    await update.message.reply_text(out[:4096])

async def ingest(update: Update, context: ContextTypes.DEFAULT_TYPE):
    path = " ".join(context.args).strip()
    if not path:
        await update.message.reply_text("⚠️ Provide an absolute file path")
        return
    await update.message.reply_text(f"📚 Ingesting {os.path.basename(path)} …")
    await proxy_call("paperclip/ingest", {"path": path})
    await update.message.reply_text("✅ Done! Now you can ask with /paper.")

async def paper(update: Update, context: ContextTypes.DEFAULT_TYPE):
    question = " ".join(context.args)
    if not question:
        await update.message.reply_text("⚠️ Provide a question after /paper")
        return
    await update.message.reply_text("🔎 Querying Paperclip …")
    out = await proxy_call("paperclip/ask", {"question": question})
    await update.message.reply_text(out[:4096])

def main():
    app = ApplicationBuilder().token(TELEGRAM_TOKEN).build()
    app.add_handler(CommandHandler("start", start))
    app.add_handler(CommandHandler("claw", claw))
    app.add_handler(CommandHandler("code", code))
    app.add_handler(CommandHandler("ingest", ingest))
    app.add_handler(CommandHandler("paper", paper))
    async def fallback(update: Update, _: ContextTypes.DEFAULT_TYPE):
        out = await proxy_call("openclaw", {"prompt": update.message.text})
        await update.message.reply_text(out[:4096])
    app.add_handler(MessageHandler(filters.TEXT & ~filters.COMMAND, fallback))
    print("🚀 Telegram bot is starting…")
    app.run_polling()

if __name__ == "__main__":
    main()