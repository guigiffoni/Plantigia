# Plantigia API

API REST do projeto Plantigia. O Oracle é a fonte de verdade do catálogo,
das plantas do usuário e das leituras de sensores; o app Flutter mantém o
SQLite como cache offline.

- Node.js 20+ (testado com 26)
- Express 4 + `oracledb` 6 em modo *thin* (sem wallet / Instant Client)
- Oracle Autonomous Database (um-way TLS via ACL)

## Estrutura

```text
api/
  src/
    config.js        # leitura do .env
    db.js            # pool Oracle, health e helpers de execução
    http.js          # envelope de erro padrão
    index.js         # app Express, /api/v1, 404 e erros
    routes/health.js
  sql/
    schema.sql                 # 10 tabelas do MVP
    admin_criar_usuario.sql    # executar como ADMIN, uma única vez
  scripts/aplicar-schema.js    # npm run db:schema
  test/health.test.js
  docs/api-contract.md
```

## Banco

1. Logado como **ADMIN** no Database Actions (ou SQL*Plus), execute
   `sql/admin_criar_usuario.sql` trocando a senha.
2. Confirme o schema e a quota:
   ```sql
   SELECT SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') FROM dual;
   ```
3. Configure o `.env` (credenciais do usuário `PLANTIGIA`, nunca `ADMIN`) e
   aplique o schema:
   ```bash
   npm install
   npm run db:schema
   ```

A connection string fica em uma única linha, entre aspas simples:

```env
DB_CONNECT_STRING='(description=(retry_count=20)(retry_delay=3)(address=(protocol=tcps)(port=1521)(host=SEU_HOST))(connect_data=(service_name=SEU_SERVICO))(security=(ssl_server_dn_match=yes)))'
```

## Executar

```bash
cp .env.example .env
chmod 600 .env
# edite DB_USER, DB_PASSWORD e DB_CONNECT_STRING
npm start
```

O servidor sobe mesmo sem Oracle; nesse caso o health responde 200 com
`db: "unavailable"`.

```text
GET http://localhost:3001/api/v1/health
{"status":"ok","db":"available","timestamp":"..."}
```

## Testes

```bash
npm test
```

## Deploy na VPS (systemd)

```bash
rsync -az --exclude node_modules --exclude .env \
  -e "ssh -i ~/.ssh/id_rsa" ./ usuario@VPS:/opt/plantigia/server/
scp -i ~/.ssh/id_rsa .env usuario@VPS:/opt/plantigia/server/.env
ssh usuario@VPS 'cd /opt/plantigia/server && chmod 600 .env && npm ci --omit=dev'
```

O unit `plantigia-api.service` usa `EnvironmentFile=/opt/plantigia/server/.env`
e escuta na porta `3001`. Libere a porta no firewalld:

```bash
sudo firewall-cmd --permanent --add-port=3001/tcp && sudo firewall-cmd --reload
```

## Autenticação (fase 3)

Sessão opaca com token de 32 bytes; o banco guarda só o SHA-256. Rotas:
`POST /auth/registro`, `POST /auth/login`, `POST /auth/logout`, `GET /me`,
`PATCH /me`. Detalhes em `docs/api-contract.md`.

## Catálogo (fase 4)

Busca pública por nome popular/científico (sem acento), ficha completa com
regiões e cuidados, CRUD de curadoria e imagem da planta. Seed curado com 14
plantas: `npm run db:seed`. Detalhes em `docs/api-contract.md`.

## Plantas do usuário, sensores e recomendação (fase 7)

- `/minhas-plantas`: lista pessoal de plantas.
- `/dispositivos` + `POST /dispositivos/:id/leituras`: ESP32 por HTTP.
- Bridge MQTT opcional: tópico `plantigia/<dispositivo>/leituras`.
- `GET /plantas/:id/leituras`: histórico paginado.
- `GET /plantas/:id/recomendacao`: cruza umidade do solo + clima → `REGAR`,
  `MANTER`, `ESPERAR` ou `SEM_DADOS`.

Simulador sem hardware:

```bash
SIM_USER=ana.silva SIM_SENHA=segredo123 SIM_PLANTA_ID=1 npm run simular
```

## Documentação

- `docs/api-contract.md` — contrato REST legível.
- `docs/openapi.yaml` — especificação OpenAPI 3 (para Swagger/Insomnia e
  geração de cliente Dart).
- `docs/flutter-integration.md` — guia de integração com Dio, base64,
  tratamento de erros e HTTPS.

## Próximas fases

Integração com o app Flutter (contrato e OpenAPI já prontos), HTTPS na VPS e
observabilidade. Notificações push estão fora de escopo.
