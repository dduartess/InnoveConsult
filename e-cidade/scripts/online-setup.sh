#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ONLINE_CONTAINER="${ONLINE_CONTAINER:-e-cidade-online-1}"

ONLINE_DB_HOST="${ONLINE_DB_HOST:-${DB_HOST:-bd}}"
ONLINE_DB_PORT="${ONLINE_DB_PORT:-${DB_PORTA:-5432}}"
ONLINE_DB_DATABASE="${ONLINE_DB_DATABASE:-${DB_DATABASE:-ecidade}}"
ONLINE_DB_USERNAME="${ONLINE_DB_USERNAME:-${DB_USERNAME:-ecidade}}"
ONLINE_DB_PASSWORD="${ONLINE_DB_PASSWORD:-${DB_PASSWORD:-ecidade}}"
ONLINE_DB_INSTITUICAO="${ONLINE_DB_INSTITUICAO:-1}"

cd "$ROOT_DIR"

echo "[1/2] Garantindo container online ativo"
docker compose up -d online bd

echo "[2/2] Configurando conexao com banco no online"
docker exec -i "$ONLINE_CONTAINER" bash -lc "cat > /var/www/html/libs/db_conn.php <<EOF
<?php
\$DB_INSTITUICAO = ${ONLINE_DB_INSTITUICAO};
\$DB_SERVIDOR='${ONLINE_DB_HOST}';
\$DB_BASEDADOS='${ONLINE_DB_DATABASE}';
\$DB_USUARIO='${ONLINE_DB_USERNAME}';
\$DB_SENHA='${ONLINE_DB_PASSWORD}';
\$DB_PORTA='${ONLINE_DB_PORT}';
global \$configsite;
\$configsite = '1';
ini_set('error_reporting','E_ALL & ~NOTICE');
?>
EOF
mkdir -p /var/www/html/tmp
chmod -R 777 /var/www/html/tmp"

echo
echo "Online configurado."
echo "Acesse: http://localhost:${ONLINE_PORT:-8181}/"
