#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DB_CONTAINER="${DB_CONTAINER:-e-cidade-bd-1}"
TRANSPARENCIA_CONTAINER="${TRANSPARENCIA_CONTAINER:-e-cidade-transparencia-1}"
TRANSPARENCIA_RESET_DB="${TRANSPARENCIA_RESET_DB:-1}"

cd "$ROOT_DIR"

echo "[1/3] Garantindo containers ativos"
docker compose up -d transparencia bd

echo "[2/4] Configurando app Transparencia no container legado"
docker exec -i "$TRANSPARENCIA_CONTAINER" bash -lc "cat > /var/www/html/app/config/database.php <<EOF
<?php
class DATABASE_CONFIG {
  var \\\$default = array(
    'driver'     => 'postgres',
    'persistent' => false,
    'host'       => '${TRANSPARENCIA_DB_HOST:-${DB_HOST:-bd}}',
    'port'       => '${TRANSPARENCIA_DB_PORT:-${DB_PORTA:-5432}}',
    'login'      => '${TRANSPARENCIA_DB_USERNAME:-${DB_USERNAME:-ecidade}}',
    'password'   => '${TRANSPARENCIA_DB_PASSWORD:-${DB_PASSWORD:-ecidade}}',
    'database'   => '${TRANSPARENCIA_DB_DATABASE:-${DB_DATABASE:-ecidade}}',
    'prefix'     => '',
    'schema'     => '${TRANSPARENCIA_DB_SCHEMA:-transparencia}',
  );
}
EOF
mkdir -p /var/www/html/app/tmp/cache/models /var/www/html/app/tmp/cache/persistent /var/www/html/app/tmp/cache/views /var/www/html/app/tmp/logs /var/www/html/app/tmp/sessions
chmod -R 777 /var/www/html/app/tmp"

echo "[3/4] Criando schemas necessarios"
if [ "$TRANSPARENCIA_RESET_DB" = "1" ]; then
  docker exec -i "$DB_CONTAINER" bash -lc "export PGPASSWORD='${TRANSPARENCIA_DB_PASSWORD:-${DB_PASSWORD:-ecidade}}'; psql -U '${TRANSPARENCIA_DB_USERNAME:-${DB_USERNAME:-ecidade}}' -d '${TRANSPARENCIA_DB_DATABASE:-${DB_DATABASE:-ecidade}}' -c \"DROP SCHEMA IF EXISTS cms CASCADE; DROP SCHEMA IF EXISTS transparencia CASCADE;\""
fi
docker exec -i "$DB_CONTAINER" bash -lc "export PGPASSWORD='${TRANSPARENCIA_DB_PASSWORD:-${DB_PASSWORD:-ecidade}}'; psql -U '${TRANSPARENCIA_DB_USERNAME:-${DB_USERNAME:-ecidade}}' -d '${TRANSPARENCIA_DB_DATABASE:-${DB_DATABASE:-ecidade}}' -c \"CREATE SCHEMA IF NOT EXISTS transparencia; CREATE SCHEMA IF NOT EXISTS cms;\""

echo "[4/4] Aplicando estrutura SQL do Transparencia"
docker cp "$ROOT_DIR/transparencia/scripts/generate_database/db/0/001.sql" "$DB_CONTAINER:/tmp/transparencia_db_0.sql"
docker cp "$ROOT_DIR/transparencia/scripts/generate_database/db/1/001.sql" "$DB_CONTAINER:/tmp/transparencia_db_1.sql"
docker cp "$ROOT_DIR/transparencia/scripts/generate_database/db/2/001.sql" "$DB_CONTAINER:/tmp/transparencia_db_2.sql"
docker exec -i "$DB_CONTAINER" bash -lc "export PGPASSWORD='${TRANSPARENCIA_DB_PASSWORD:-${DB_PASSWORD:-ecidade}}'; psql -v ON_ERROR_STOP=1 -U '${TRANSPARENCIA_DB_USERNAME:-${DB_USERNAME:-ecidade}}' -d '${TRANSPARENCIA_DB_DATABASE:-${DB_DATABASE:-ecidade}}' <<'SQL'
SET search_path TO transparencia, public;
\i /tmp/transparencia_db_0.sql
\i /tmp/transparencia_db_1.sql
\i /tmp/transparencia_db_2.sql
CREATE TABLE IF NOT EXISTS cms.configuracoes (
  id serial PRIMARY KEY,
  contador_visitas boolean default true
);
CREATE INDEX IF NOT EXISTS configuracoes_id_in ON cms.configuracoes USING btree (id);
INSERT INTO cms.configuracoes (contador_visitas)
SELECT true
WHERE NOT EXISTS (SELECT 1 FROM cms.configuracoes);

CREATE TABLE IF NOT EXISTS cms.users (
  id serial PRIMARY KEY,
  name character varying(150),
  login character varying(100),
  password character varying(256),
  user_id integer
);
INSERT INTO cms.users (id, name, login, password, user_id)
SELECT 1, 'Admin', 'admin@dbseller.com.br', '96494ac4ddfbea245ef916aba40b30d80ca4b848', NULL
WHERE NOT EXISTS (SELECT 1 FROM cms.users WHERE id = 1);

CREATE TABLE IF NOT EXISTS cms.menus (
  id serial PRIMARY KEY,
  name character varying(100),
  ajax boolean DEFAULT TRUE,
  static boolean DEFAULT TRUE,
  plugin character varying(100),
  controller character varying(100),
  action character varying(100),
  params character varying(150),
  upload boolean DEFAULT FALSE,
  file character varying(200),
  content text,
  lft integer,
  rght integer,
  parent_id integer,
  visible boolean default true
);
ALTER TABLE IF EXISTS transparencia.visitantes SET SCHEMA cms;
SQL"

echo
echo "Transparencia configurado."
echo "Acesse: http://localhost:${TRANSPARENCIA_PORT:-8383}/"
