#!/usr/bin/env bash
set -euo pipefail
umask 077

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$BASE_DIR/.env"
COMPOSE_FILE="$BASE_DIR/docker-compose.yml"
SQLITE_SRC="$BASE_DIR/n8n-data/database.sqlite"
BACKUP_ROOT="$BASE_DIR/backups"
PASS_FILE="${HYERA_BACKUP_PASS_FILE:-$HOME/.hyera_backup_pass}"
PG_IMAGE="${HYERA_PG_IMAGE:-postgres:17-alpine}"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "ERROR: .env tidak ditemukan di $ENV_FILE" >&2
  exit 1
fi
if [[ ! -f "$COMPOSE_FILE" ]]; then
  echo "ERROR: docker-compose.yml tidak ditemukan di $COMPOSE_FILE" >&2
  exit 1
fi
if [[ ! -f "$SQLITE_SRC" ]]; then
  echo "ERROR: database.sqlite tidak ditemukan di $SQLITE_SRC" >&2
  exit 1
fi
if [[ ! -s "$PASS_FILE" ]]; then
  echo "ERROR: File passphrase enkripsi tidak ditemukan atau kosong: $PASS_FILE" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

if [[ -z "${SUPABASE_DB_URL:-}" ]]; then
  echo "ERROR: SUPABASE_DB_URL belum diisi di $ENV_FILE" >&2
  exit 1
fi

TIMESTAMP="$(date +"%Y%m%d_%H%M%S")"
SNAP_DIR="$BACKUP_ROOT/$TIMESTAMP"
TMP_DIR="$BACKUP_ROOT/.tmp_${TIMESTAMP}"

cleanup_tmp() {
  rm -rf "$TMP_DIR"
}
trap cleanup_tmp EXIT

mkdir -p "$BACKUP_ROOT" "$TMP_DIR"
chmod 700 "$BACKUP_ROOT" "$TMP_DIR"

# 1. Backup n8n SQLite secara konsisten (aman saat container hidup)
python3 -c "
import sqlite3
src = sqlite3.connect('$SQLITE_SRC')
dst = sqlite3.connect('$TMP_DIR/database.sqlite')
src.backup(dst)
dst.close()
src.close()
"

# 2. Backup PostgreSQL Supabase (format custom UTF-8 agar key '=' utuh byte-for-byte)
docker run --rm --network host \
  -v "$TMP_DIR:/out" \
  -e SUPABASE_DB_URL="$SUPABASE_DB_URL" \
  "$PG_IMAGE" \
  sh -c 'pg_dump "$SUPABASE_DB_URL" --format=custom --encoding=UTF8 --no-owner --no-privileges -f /out/hyera_postgres.dump'

# 3. Kemas & enkripsi .env + docker-compose.yml sejak awal (OpenSSL AES-256-CBC PBKDF2)
tar -czf - -C "$BASE_DIR" .env docker-compose.yml | \
  openssl enc -aes-256-cbc -pbkdf2 -iter 100000 -salt \
    -pass "file:$PASS_FILE" \
    -out "$TMP_DIR/config_secrets.tar.gz.enc"
chmod 600 "$TMP_DIR/config_secrets.tar.gz.enc"

# 4. Catat manifest & checksum
N8N_IMAGE="$(docker inspect -f '{{.Config.Image}}' hyera-n8n 2>/dev/null || echo 'unknown')"
N8N_VERSION="$(docker exec hyera-n8n n8n --version 2>/dev/null || echo 'unknown')"
CHAT_ROWS="$(docker run --rm --network host -e SUPABASE_DB_URL="$SUPABASE_DB_URL" "$PG_IMAGE" \
  sh -c 'psql "$SUPABASE_DB_URL" -Atc "SELECT count(*) FROM hyera_chat_histories;"' 2>/dev/null || echo 'unknown')"

cat > "$TMP_DIR/manifest.txt" <<EOF
timestamp=$TIMESTAMP
n8n_image=$N8N_IMAGE
n8n_version=$N8N_VERSION
hyera_chat_histories_count=$CHAT_ROWS
encryption=openssl-aes-256-cbc-pbkdf2-100000
EOF

(
  cd "$TMP_DIR"
  sha256sum database.sqlite hyera_postgres.dump config_secrets.tar.gz.enc manifest.txt > SHA256SUMS
)

# Pindahkan ke folder snapshot final secara atomik setelah semua tahap sukses
mv "$TMP_DIR" "$SNAP_DIR"
chmod 700 "$SNAP_DIR"
trap - EXIT

# 5. Retensi 7 hari — hanya berjalan setelah seluruh backup baru sukses
find "$BACKUP_ROOT" -maxdepth 1 -mindepth 1 -type d -name "20*" -mtime +7 -exec rm -rf {} +
find "$BACKUP_ROOT" -maxdepth 1 -name "database_*.sqlite" -type f -mtime +7 -delete

echo "Backup sukses: $SNAP_DIR"
