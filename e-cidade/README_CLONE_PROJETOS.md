# Clone dos Projetos (completos e individuais)

Este guia mostra como clonar o ecossistema em qualquer máquina, tanto via repositório principal quanto por projeto separado.

## 1) Repositórios usados neste ambiente

### Forks (edição)

- `e-cidade`: `git@github.com:dduartess/e-cidade.git`
- `online`: `git@github.com:dduartess/online.git`
- `transparencia`: `git@github.com:dduartess/transparencia.git`

### Upstreams (referência)

- `e-cidade`: `https://github.com/e-cidade/e-cidade.git`
- `online`: `https://github.com/e-cidade/online.git`
- `transparencia`: `https://github.com/e-cidade/transparencia.git`
- `ecidade_login`: `https://github.com/e-cidade/ecidade_login.git`
- `user_backend_sql_raw`: `https://github.com/vitormattos/user_backend_sql_raw.git` (branch `fork`)

## 2) Opção recomendada: clonar o projeto principal com submódulos

Use esta opção quando você quer tudo já integrado (`e-cidade`, `online`, `transparencia`, `ecidade_login`, `user_backend_sql_raw`).

```bash
cd /opt
git clone --recurse-submodules git@github.com:dduartess/e-cidade.git
cd e-cidade
```

Se clonou sem `--recurse-submodules`:

```bash
git submodule update --init --recursive
```

Atualizar submódulos para os commits versionados no projeto principal:

```bash
git submodule update --init --recursive
```

## 3) Opção individual: clonar cada projeto separadamente

Use quando você quer trabalhar em cada repositório isolado.

```bash
cd /opt

# e-cidade (projeto principal)
git clone git@github.com:dduartess/e-cidade.git e-cidade

# online (fork/repo próprio)
git clone git@github.com:dduartess/online.git online

# transparência (fork)
git clone git@github.com:dduartess/transparencia.git transparencia

# app Nextcloud de login e-Cidade (oficial)
git clone https://github.com/e-cidade/ecidade_login.git ecidade_login

# backend SQL raw do Nextcloud (fork usado na integração)
git clone -b fork https://github.com/vitormattos/user_backend_sql_raw.git user_backend_sql_raw
```

Se o clone tentar `https://github.com/dduartess/user_backend_sql_raw.git`, essa URL está incorreta para este setup.
Use exatamente a URL acima (repositório público do `vitormattos`).

Alternativa via SSH:

```bash
git clone -b fork git@github.com:vitormattos/user_backend_sql_raw.git user_backend_sql_raw
```

## 4) Vincular projetos individuais ao compose do e-cidade

Se você clonou separado, a estrutura sugerida é:

```text
/opt
  /e-cidade
  /online
  /transparencia
  /ecidade_login
  /user_backend_sql_raw
```

Depois, ajuste `docker-compose.yml` do `e-cidade` para apontar volumes para esses caminhos externos, se necessário.

## 5) Conferência rápida pós-clone

No projeto principal (`e-cidade`):

```bash
cd /opt/e-cidade
git submodule status
```

Esperado: listar `online`, `transparencia`, `ecidade_login`, `user_backend_sql_raw` com hash fixado.

## 6) Atualização futura

### Projeto principal + submódulos

```bash
cd /opt/e-cidade
git pull
git submodule update --init --recursive
```

### Projetos individuais

```bash
cd /opt/online && git pull
cd /opt/transparencia && git pull
cd /opt/ecidade_login && git pull
cd /opt/user_backend_sql_raw && git pull
```

## 7) Observações importantes

- Para ambientes de produção, prefira sempre o clone do projeto principal com submódulos travados em commit.
- Para desenvolvimento, clone individual facilita commits e PRs por repositório.
- Se usar HTTPS em vez de SSH, troque as URLs `git@github.com:` por `https://github.com/...`.
