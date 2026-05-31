#!/usr/bin/env bash
set -euo pipefail

DB_HOST="${ECIDADE_DB_HOST:-${DB_HOST:-bd}}"
DB_PORT="${ECIDADE_DB_PORT:-${DB_PORTA:-5432}}"
DB_NAME="${ECIDADE_DB_NAME:-${DB_DATABASE:-ecidade}}"
DB_USER="${ECIDADE_DB_USER:-${DB_USERNAME:-ecidade}}"
DB_PASS="${ECIDADE_DB_PASS:-${DB_PASSWORD:-ecidade}}"
DB_SCHEMA="${ECIDADE_DB_SCHEMA:-public}"

echo "# Snippet para config.php do Nextcloud"
echo "# Requer os apps: ecidade_login e user_backend_sql_raw habilitados"
cat <<PHP
'user_backend_sql_raw' =>
array (
  'db_type' => 'pgsql',
  'db_host' => '${DB_HOST}',
  'db_port' => '${DB_PORT}',
  'db_name' => '${DB_NAME}',
  'db_user' => '${DB_USER}',
  'db_password' => '${DB_PASS}',
  'queries' =>
  array (
    'get_password_hash_for_user' => 'SELECT senha AS password_hash FROM ${DB_SCHEMA}.db_usuarios WHERE login = :username AND usuarioativo = 1 LIMIT 1',
    'user_exists' => 'SELECT EXISTS(SELECT 1 FROM ${DB_SCHEMA}.db_usuarios WHERE login = :username AND usuarioativo = 1)',
    'get_users' => 'SELECT login AS user FROM ${DB_SCHEMA}.db_usuarios WHERE usuarioativo = 1 AND (login LIKE :search OR nome LIKE :search)',
    'set_password_hash_for_user' => 'UPDATE ${DB_SCHEMA}.db_usuarios SET senha = :new_password_hash WHERE login = :username',
    'get_display_name' => 'SELECT nome AS display_name FROM ${DB_SCHEMA}.db_usuarios WHERE login = :username LIMIT 1',
  ),
  'validation_password_class' => '\\\\OCA\\\\EcidadeLogin\\\\HashPassword',
  'hash_algorithm_for_new_passwords' => '\\\\OCA\\\\EcidadeLogin\\\\HashPassword',
),
PHP
