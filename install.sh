#!/usr/bin/env bash
set -euo pipefail
umask 077
for cmd in git docker; do
  command -v "$cmd" >/dev/null || { echo "Install $cmd first." >&2; exit 1; }
done
docker compose version >/dev/null
docker info >/dev/null
dir="${INSTALL_DIR:-$HOME/telegram-reader}"
repo=https://github.com/dimastrum/telegram-reader.git
if [[ -d "$dir/.git" ]]; then
  [[ "$(git -C "$dir" remote get-url origin)" == "$repo" ]] || { echo "Unexpected origin" >&2; exit 1; }
  git -C "$dir" pull --ff-only
elif [[ -e "$dir" ]]; then
  echo "Destination already exists: $dir" >&2; exit 1
else
  git clone "$repo" "$dir"
fi
cd "$dir"
mkdir -p data
chmod 700 data
if [[ ! -e .env ]]; then
  cp .env.example .env
fi
chmod 600 .env
docker compose build
printf '\nInstalled in %s\nEdit .env with your Telegram API credentials, then run:\n  cd %q\n  docker compose run --rm reader auth\n' "$dir" "$dir"

cat <<'GUIDE'

=== Telegram API credentials ===
1. Open https://my.telegram.org/
2. Sign in with your Telegram phone number and confirmation code.
3. Select "API development tools".
4. Create an application (if you do not already have one):
   App title: Telegram Reader
   Short name: telegramreader (or another available alphanumeric name)
   Platform: Other
   URL: leave empty
   Description: Personal Telegram message reader
5. Copy App api_id and App api_hash.
   Official guide: https://core.telegram.org/api/obtaining_api_id

GUIDE
printf 'Edit your local credentials:\n  cd %q\n  nano .env\n' "$dir"
cat <<'GUIDE'
Example .env (replace both values):
  TG_API_ID=12345678
  TG_API_HASH=your_api_hash_here

Save in nano: Ctrl+O, Enter, Ctrl+X.

Then sign in:
  docker compose run --rm reader auth

Enter your phone (+country code), Telegram login code and 2FA password if requested.
Alternatively, scan a QR code from another screen:
  docker compose run --rm reader auth-qr

Verify:
  docker compose run --rm reader status

Never share your API hash, login code, password or session file.
GUIDE
