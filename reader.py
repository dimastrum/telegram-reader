import argparse
import asyncio
import json
import os
from telethon import TelegramClient, errors
from getpass import getpass

os.umask(0o077)

async def main():
    p = argparse.ArgumentParser()
    p.add_argument("command", choices=["auth", "auth-qr", "status", "dialogs", "history", "search"])
    p.add_argument("--chat")
    p.add_argument("--query")
    p.add_argument("--limit", type=int, default=30)
    a = p.parse_args()
    if not 1 <= a.limit <= 200:
        p.error("limit must be 1..200")
    if a.command == "history" and not a.chat:
        p.error("history requires --chat")
    if a.command == "search" and not a.query:
        p.error("search requires --query")
    client = TelegramClient("/data/account", int(os.environ["TG_API_ID"]), os.environ["TG_API_HASH"], device_model="Home server", system_version="Linux", lang_code="ru", system_lang_code="ru-RU")
    await client.connect()
    try:
        if a.command == "auth-qr":
            if not await client.is_user_authorized():
                qr = await client.qr_login()
                print("Open this private login link on your Telegram device:", flush=True)
                import qrcode
                image = qrcode.QRCode(border=4)
                image.add_data(qr.url)
                image.make(fit=True)
                image.print_ascii(tty=False, invert=True)
                print("Scan the QR code in Telegram before it expires.", flush=True)
                try:
                    await qr.wait()
                except errors.SessionPasswordNeededError:
                    await client.sign_in(password=getpass("2FA password: "))
                except asyncio.TimeoutError:
                    raise SystemExit("Login link expired; run auth-qr again")
            print("Authorized")
            return
        if a.command == "auth":
            if not await client.is_user_authorized():
                phone = input('Phone (+country code): ').strip()
                sent = await client.send_code_request(phone)
                print('Delivery:', type(sent.type).__name__, flush=True)
                print('Next delivery:', type(sent.next_type).__name__ if sent.next_type else 'none', flush=True)
                print('Timeout:', sent.timeout, flush=True)
                code = getpass('Telegram code: ')
                try:
                    await client.sign_in(phone, code, phone_code_hash=sent.phone_code_hash)
                except errors.SessionPasswordNeededError:
                    await client.sign_in(password=getpass('2FA password: '))
            print("Authorized")
            return
        authorized = await client.is_user_authorized()
        if a.command == "status":
            print(json.dumps({"authorized": authorized}))
            return
        if not authorized:
            raise SystemExit("Run auth interactively first")
        if a.command == "dialogs":
            rows = [{"id": d.id, "name": d.name} async for d in client.iter_dialogs(limit=a.limit)]
        else:
            chat = a.chat
            if chat and chat.lstrip("-").isdigit():
                chat = int(chat)
                await client.get_dialogs()
            rows = []
            async for m in client.iter_messages(chat, search=a.query if a.command == "search" else None, limit=a.limit):
                rows.append({"id": m.id, "chat_id": m.chat_id, "sender_id": m.sender_id, "date": m.date.isoformat() if m.date else None, "text": m.message})
        print(json.dumps(rows, ensure_ascii=False))
    finally:
        await client.disconnect()

if __name__ == "__main__":
    asyncio.run(main())
