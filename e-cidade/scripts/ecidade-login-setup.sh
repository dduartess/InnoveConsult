#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

NEXTCLOUD_CONTAINER="${NEXTCLOUD_CONTAINER:-e-cidade-nextcloud-1}"
NEXTCLOUD_URL="${NEXTCLOUD_URL:-http://localhost:${NEXTCLOUD_PORT:-8585}}"

NEXTCLOUD_DB_HOST="${NEXTCLOUD_DB_HOST:-nextcloud_db}"
NEXTCLOUD_DB_NAME="${NEXTCLOUD_DB_NAME:-nextcloud}"
NEXTCLOUD_DB_USER="${NEXTCLOUD_DB_USER:-nextcloud}"
NEXTCLOUD_DB_PASSWORD="${NEXTCLOUD_DB_PASSWORD:-nextcloud}"
NEXTCLOUD_ADMIN_USER="${NEXTCLOUD_ADMIN_USER:-admin}"
NEXTCLOUD_ADMIN_PASSWORD="${NEXTCLOUD_ADMIN_PASSWORD:-admin}"

ECIDADE_DB_HOST="${ECIDADE_DB_HOST:-${DB_HOST:-bd}}"
ECIDADE_DB_PORT="${ECIDADE_DB_PORT:-${DB_PORTA:-5432}}"
ECIDADE_DB_NAME="${ECIDADE_DB_NAME:-${DB_DATABASE:-ecidade}}"
ECIDADE_DB_USER="${ECIDADE_DB_USER:-${DB_USERNAME:-ecidade}}"
ECIDADE_DB_PASS="${ECIDADE_DB_PASS:-${DB_PASSWORD:-ecidade}}"
ECIDADE_DB_SCHEMA="${ECIDADE_DB_SCHEMA:-configuracoes}"

echo "[1/6] Subindo containers do Nextcloud"
docker compose up -d nextcloud_db nextcloud

echo "[2/6] Aguardando endpoint do Nextcloud"
for i in {1..180}; do
  if curl -fsS "$NEXTCLOUD_URL/status.php" >/dev/null 2>&1; then
    break
  fi
  sleep 2
done
curl -fsS "$NEXTCLOUD_URL/status.php" >/dev/null

echo "[3/6] Garantindo instalacao inicial do Nextcloud"
if ! docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ status | rg -q "installed: true"; then
  docker exec -u root "$NEXTCLOUD_CONTAINER" bash -lc "mkdir -p /var/www/html/apps /var/www/html/custom_apps && chown -R www-data:www-data /var/www/html/apps /var/www/html/custom_apps /var/www/html/config /var/www/html/data"
  docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ maintenance:install \
    --database mysql \
    --database-host "$NEXTCLOUD_DB_HOST" \
    --database-name "$NEXTCLOUD_DB_NAME" \
    --database-user "$NEXTCLOUD_DB_USER" \
    --database-pass "$NEXTCLOUD_DB_PASSWORD" \
    --admin-user "$NEXTCLOUD_ADMIN_USER" \
    --admin-pass "$NEXTCLOUD_ADMIN_PASSWORD"
fi

echo "[4/6] Habilitando apps de login"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ app:enable user_backend_sql_raw || true
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ app:enable ecidade_login || true

echo "[5/6] Gravando config user_backend_sql_raw"
cat > /tmp/set_nextcloud_backend.php <<'PHP'
<?php
$f = '/var/www/html/config/config.php';
include $f;
if (!isset($CONFIG) || !is_array($CONFIG)) {
  $CONFIG = [];
}

$CONFIG['trusted_domains'] = array_values(array_unique(array_merge($CONFIG['trusted_domains'] ?? [], ['localhost', '127.0.0.1'])));

$schema = getenv('ECIDADE_DB_SCHEMA') ?: 'configuracoes';
$host   = getenv('ECIDADE_DB_HOST') ?: 'bd';
$port   = getenv('ECIDADE_DB_PORT') ?: '5432';
$dbname = getenv('ECIDADE_DB_NAME') ?: 'ecidade';
$dbuser = getenv('ECIDADE_DB_USER') ?: 'ecidade';
$dbpass = getenv('ECIDADE_DB_PASS') ?: 'ecidade';

$CONFIG['user_backend_sql_raw'] = [
  'dsn' => "pgsql:host={$host};port={$port};dbname={$dbname}",
  'db_user' => $dbuser,
  'db_password' => $dbpass,
  'queries' => [
    'get_password_hash_for_user' => "SELECT senha AS password_hash FROM {$schema}.db_usuarios WHERE login = :username AND usuarioativo = 1 LIMIT 1",
    'user_exists' => "SELECT EXISTS(SELECT 1 FROM {$schema}.db_usuarios WHERE login = :username AND usuarioativo = 1)",
    'get_users' => "SELECT login AS user FROM {$schema}.db_usuarios WHERE usuarioativo = 1 AND (login ILIKE :search OR nome ILIKE :search)",
    'set_password_hash_for_user' => "UPDATE {$schema}.db_usuarios SET senha = :new_password_hash WHERE login = :username",
    'get_display_name' => "SELECT nome AS display_name FROM {$schema}.db_usuarios WHERE login = :username LIMIT 1",
  ],
  'validation_password_class' => '\\OCA\\EcidadeLogin\\HashPassword',
  'hash_algorithm_for_new_passwords' => '\\OCA\\EcidadeLogin\\HashPassword',
];

file_put_contents($f, '<?php' . PHP_EOL . '$CONFIG = ' . var_export($CONFIG, true) . ';' . PHP_EOL);
PHP

docker cp /tmp/set_nextcloud_backend.php "$NEXTCLOUD_CONTAINER":/tmp/set_nextcloud_backend.php
docker exec -u root \
  -e ECIDADE_DB_SCHEMA="$ECIDADE_DB_SCHEMA" \
  -e ECIDADE_DB_HOST="$ECIDADE_DB_HOST" \
  -e ECIDADE_DB_PORT="$ECIDADE_DB_PORT" \
  -e ECIDADE_DB_NAME="$ECIDADE_DB_NAME" \
  -e ECIDADE_DB_USER="$ECIDADE_DB_USER" \
  -e ECIDADE_DB_PASS="$ECIDADE_DB_PASS" \
  "$NEXTCLOUD_CONTAINER" php /tmp/set_nextcloud_backend.php
docker exec -u root "$NEXTCLOUD_CONTAINER" rm -f /tmp/set_nextcloud_backend.php
rm -f /tmp/set_nextcloud_backend.php

docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ maintenance:repair >/dev/null

echo "[6/6] Validando backend de usuarios"
docker exec -u www-data "$NEXTCLOUD_CONTAINER" php occ user:list --limit=5 >/dev/null

echo "Concluido: Nextcloud integrado com login do e-Cidade."
echo "URL: $NEXTCLOUD_URL"
echo "Admin Nextcloud: $NEXTCLOUD_ADMIN_USER / $NEXTCLOUD_ADMIN_PASSWORD"
