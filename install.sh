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
