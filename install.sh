#!/usr/bin/env bash
set -euo pipefail
umask 077
for cmd in git docker; do
  command -v "$cmd" >/dev/null || { echo "Сначала установите $cmd." >&2; exit 1; }
done
docker compose version >/dev/null
docker info >/dev/null
dir="${INSTALL_DIR:-$HOME/telegram-reader}"
repo=https://github.com/dimastrum/telegram-reader.git
if [[ -d "$dir/.git" ]]; then
  [[ "$(git -C "$dir" remote get-url origin)" == "$repo" ]] || { echo "Неожиданный адрес репозитория" >&2; exit 1; }
  git -C "$dir" pull --ff-only
elif [[ -e "$dir" ]]; then
  echo "Каталог уже существует: $dir" >&2; exit 1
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
printf '\nУстановка завершена: %s\n' "$dir"
cat <<'GUIDE'

=== Получение API ID и API Hash ===
1. Откройте https://my.telegram.org/
2. Войдите по номеру телефона и коду из Telegram.
3. Выберите API development tools.
4. Создайте приложение (если его ещё нет):
   App title: Telegram Reader
   Short name: telegramreader (или другое свободное имя латиницей)
   Platform: Other
   URL: оставьте пустым
   Description: Personal Telegram message reader
5. Скопируйте App api_id и App api_hash.
   Документация: https://core.telegram.org/api/obtaining_api_id

GUIDE
printf 'Откройте файл настроек:\n  cd %q\n  nano .env\n' "$dir"
cat <<'GUIDE'
Пример содержимого .env (подставьте свои значения):
  TG_API_ID=12345678
  TG_API_HASH=your_api_hash_here

Сохраните файл: Ctrl+O, Enter, Ctrl+X.

=== Авторизация в Telegram ===
  docker compose run --rm reader auth

Введите номер телефона в международном формате, код из Telegram
и пароль двухэтапной аутентификации, если он запрошен.

Альтернативный вход по QR-коду:
  docker compose run --rm reader auth-qr

На телефоне откройте Telegram → Настройки → Устройства →
Подключить устройство и отсканируйте QR-код с другого экрана.

=== Проверка авторизации ===
  docker compose run --rm reader status

Ожидаемый результат: {"authorized": true}

Не передавайте никому API Hash, код входа, пароль и файл сессии.
GUIDE
