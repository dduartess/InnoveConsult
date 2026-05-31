#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DB_DUMP_REPO_URL="${DB_DUMP_REPO_URL:-https://github.com/e-cidade/base-dados-ecidade.git}"
DB_DUMP_REPO_DIR="${DB_DUMP_REPO_DIR:-$ROOT_DIR/../base-dados-ecidade}"
DB_DUMP_BZ2="${DB_DUMP_BZ2:-dump_e-cidade-zerada.sql.bz2}"
DB_DUMP_SQL="${DB_DUMP_SQL:-dump_e-cidade-zerada.sql}"

cd "$ROOT_DIR"

echo "[1/8] Preparando .env"
if [ ! -f .env ]; then
  cp .env.example .env
fi

echo "[2/8] Subindo containers"
docker compose up -d --build

echo "[3/8] Aguardando banco ficar healthy"
until [ "$(docker inspect -f '{{.State.Health.Status}}' e-cidade-bd-1 2>/dev/null || true)" = "healthy" ]; do
  sleep 3
done

echo "[4/8] Obtendo dump oficial em: $DB_DUMP_REPO_DIR"
if [ ! -d "$DB_DUMP_REPO_DIR/.git" ]; then
  git clone "$DB_DUMP_REPO_URL" "$DB_DUMP_REPO_DIR"
fi

echo "[5/8] Extraindo dump"
cd "$DB_DUMP_REPO_DIR"
if [ ! -f "$DB_DUMP_SQL" ]; then
  bunzip2 -kf "$DB_DUMP_BZ2"
fi

echo "[6/8] Restaurando dump no PostgreSQL"
docker cp "$DB_DUMP_REPO_DIR/$DB_DUMP_SQL" e-cidade-bd-1:/tmp/"$DB_DUMP_SQL"
docker exec -i e-cidade-bd-1 psql -U ecidade ecidade -f /tmp/"$DB_DUMP_SQL"

cd "$ROOT_DIR"

echo "[7/8] Instalando Desktop extension"
docker exec -i e-cidade-web-1 bash -lc "mkdir -p /var/www/html/extension/log"
docker exec -i e-cidade-web-1 bash -lc "cd /var/www/html/extension/data/extension && cp -f Desktop.data.dist Desktop.data"
docker exec -i e-cidade-web-1 bash -lc "cd /var/www/html/extension/modification/data/modification && cp -f dbportal-v3-desktop.data.dist dbportal-v3-desktop.data"
docker exec -i e-cidade-web-1 bash -lc "cd /var/www/html && bin/v3/extension/uninstall Desktop dbseller || true"
docker exec -i e-cidade-web-1 bash -lc "cd /var/www/html && bin/v3/extension/install Desktop dbseller"

echo "[8/9] Validando stack"
docker compose ps
curl -fsS "http://localhost:${APP_PORT:-8282}" >/dev/null && echo "e-Cidade HTTP OK"
curl -fsS "http://localhost:${ADMINER_PORT:-8484}" >/dev/null && echo "Adminer HTTP OK"
docker exec -i e-cidade-bd-1 psql -U ecidade -d ecidade -c "select current_database(), current_user;"

echo "[9/9] Configurando modulo Transparencia"
"$ROOT_DIR/scripts/transparencia-setup.sh"
curl -fsS "http://localhost:${TRANSPARENCIA_PORT:-8383}" >/dev/null && echo "Transparencia HTTP OK"

echo "[10/10] Configurando modulo Online"
"$ROOT_DIR/scripts/online-setup.sh"
curl -fsS "http://localhost:${ONLINE_PORT:-8181}" >/dev/null && echo "Online HTTP OK"

cat <<'EOF'

Setup finalizado.

Diagnostico rapido:
  docker compose logs -f web
  docker compose logs -f bd
  docker compose ps

Problemas comuns:
  - Locale/LATIN1: remova o volume do banco e recrie os containers.
  - Restore incompleto: rode novamente a etapa de restore do dump.
  - Permissao em extensoes: valide existencia de /var/www/html/extension/log.
EOF
