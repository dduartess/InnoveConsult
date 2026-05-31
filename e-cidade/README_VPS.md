# Deploy na VPS - e-Cidade + Online + Transparência + Nextcloud

Este guia sobe o ambiente completo em Docker, já com:

- `e-cidade` (web principal)
- `online`
- `transparencia`
- `nextcloud` + `ecidade_login`
- banco PostgreSQL em UTF-8 (`ecidade_utf8`)

## 1) Pré-requisitos

Na VPS (Ubuntu/Debian recomendado):

- Docker
- Docker Compose plugin (`docker compose`)
- Git
- Portas liberadas no firewall:
  - `8282` (e-cidade)
  - `8181` (online)
  - `8383` (transparência)
  - `8585` (nextcloud)
  - `8484` (adminer, opcional)

## 2) Clone do projeto

```bash
cd /opt
git clone --recurse-submodules <URL_DO_SEU_REPO_E-CIDADE.git>
cd e-cidade
```

Se já clonou sem submódulos:

```bash
git submodule update --init --recursive
```

## 3) Configurar ambiente

```bash
cp .env.example .env
```

Confirme no `.env` (valores padrão):

- `APP_PORT=8282`
- `ONLINE_PORT=8181`
- `TRANSPARENCIA_PORT=8383`
- `NEXTCLOUD_PORT=8585`
- `ADMINER_PORT=8484`
- `DB_HOST=bd`
- `DB_PORTA=5432`
- `DB_DATABASE=ecidade_utf8`
- `DB_USERNAME=ecidade`
- `DB_PASSWORD=ecidade`
- `ONLINE_DB_DATABASE=ecidade_utf8`
- `TRANSPARENCIA_DB_DATABASE=ecidade_utf8`

## 4) Subir os containers

```bash
docker compose up -d --build
```

Validar status:

```bash
docker compose ps
```

## 5) Configurar Nextcloud integrado ao e-Cidade

Executar script de setup (idempotente):

```bash
./scripts/ecidade-login-setup.sh
```

Esse script:

1. sobe `nextcloud_db` e `nextcloud`
2. instala Nextcloud se necessário
3. habilita apps `ecidade_login` e `user_backend_sql_raw`
4. grava configuração do backend SQL de usuários
5. valida listagem de usuários do e-Cidade via `occ user:list`

## 6) Validação pós-deploy

### 6.1 Banco UTF-8

```bash
docker exec -i e-cidade-bd-1 psql -U ecidade -d ecidade_utf8 -c "SHOW SERVER_ENCODING;"
```

Esperado: `UTF8`.

### 6.2 Serviços HTTP

- e-Cidade: `http://IP_DA_VPS:8282/login.php`
- Online: `http://IP_DA_VPS:8181/`
- Transparência: `http://IP_DA_VPS:8383/`
- Nextcloud: `http://IP_DA_VPS:8585/`
- Adminer (opcional): `http://IP_DA_VPS:8484/`

### 6.3 Validação Nextcloud

```bash
docker exec -u www-data e-cidade-nextcloud-1 php occ status
docker exec -u www-data e-cidade-nextcloud-1 php occ app:list | grep -E "ecidade_login|user_backend_sql_raw"
```

## 7) Operação diária

Subir/parar/reiniciar:

```bash
docker compose up -d
docker compose down
docker compose restart
```

Logs:

```bash
docker compose logs -f web
docker compose logs -f online
docker compose logs -f transparencia
docker compose logs -f nextcloud
docker compose logs -f bd
```

## 8) Atualizar versão (redeploy)

```bash
cd /opt/e-cidade
git pull
git submodule update --init --recursive
docker compose up -d --build
./scripts/ecidade-login-setup.sh
```

## 9) Troubleshooting rápido

### 9.1 Texto com caractere quebrado

- Confirme que está usando `ecidade_utf8` no `.env`.
- Confirme no banco:

```bash
docker exec -i e-cidade-bd-1 psql -U ecidade -d ecidade_utf8 -c "SHOW SERVER_ENCODING;"
```

### 9.2 Nextcloud não sobe (503/500)

```bash
docker compose logs --tail=200 nextcloud
docker exec -u www-data e-cidade-nextcloud-1 php occ status
```

Se necessário, rode novamente:

```bash
./scripts/ecidade-login-setup.sh
```

### 9.3 Permissão em runtime do Nextcloud

Não versione `docker/nextcloud/` no Git. Esse diretório contém dados do container e já está no `.gitignore`.

## 10) Segurança mínima para produção

- Trocar todas as senhas padrão (`.env`)
- Restringir `8484` (Adminer) por firewall ou remover em produção
- Colocar reverse proxy com HTTPS (Nginx/Traefik + Let's Encrypt)
- Habilitar rotina de backup de:
  - volume do PostgreSQL
  - `docker/nextcloud/html`
  - `docker/nextcloud/db`
