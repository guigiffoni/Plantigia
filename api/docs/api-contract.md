# Contrato REST — Plantigia

Base URL: `/api/v1`
Formato: JSON UTF-8. Datas em ISO-8601 UTC.
Autenticação: `Authorization: Bearer <token>` nas rotas privadas (fase 3).

## Envelope de erro

```json
{
  "error": {
    "code": "CODIGO_ESTAVEL",
    "message": "Mensagem legível",
    "details": []
  }
}
```

| HTTP | Código | Quando ocorre |
|---|---|---|
| 400 | `VALIDACAO` | Payload inválido. |
| 400 | `JSON_INVALIDO` | Corpo não é JSON válido. |
| 401 | `CREDENCIAIS_INVALIDAS` | Login recusado. |
| 401 | `NAO_AUTENTICADO` | Token ausente. |
| 401 | `SESSAO_EXPIRADA` | Token inválido ou expirado. |
| 404 | `NAO_ENCONTRADO` | Rota ou recurso inexistente. |
| 409 | `CONFLITO` | Violação de unicidade (ex.: username/planta). |
| 503 | `BANCO_INDISPONIVEL` | Oracle não configurado ou indisponível. |
| 500 | `ERRO_INTERNO` | Erro inesperado. |

## Fase 1 — implementado

### `GET /health`

Público.

```json
{
  "status": "ok",
  "db": "available",
  "timestamp": "2026-11-29T23:41:48.025Z"
}
```

`db` é `available` ou `unavailable`. O health responde imediatamente; a conexão
com o Oracle evolui em segundo plano.

## Fase 3 — autenticação (implementado)

Sessão opaca: o servidor devolve um token aleatório de 32 bytes (hex) e guarda
apenas o SHA-256 em `sessao.token_hash`. Validade padrão de 30 dias.

### `POST /auth/registro`

Público.

```json
{
  "nome": "Ana Silva",
  "username": "ana.silva",
  "senha": "segredo123"
}
```

Resposta `201`:

```json
{
  "token": "token-opaco",
  "expiraEm": "2026-12-29T23:00:00.000Z",
  "usuario": { "id": 1, "nome": "Ana Silva", "username": "ana.silva" }
}
```

Regras: nome com 2 a 120 caracteres; username com 3 a 40 caracteres
(`a-z`, `0-9`, `.`, `_`, `-`, normalizado para minúsculas); senha com 8 a 72
caracteres. Username repetido retorna `409 USERNAME_EM_USO`.

### `POST /auth/login`

Público. Mesmo corpo sem `nome`; mesma resposta do registro.
Credenciais erradas retornam `401 CREDENCIAIS_INVALIDAS` sem indicar se o
username existe.

### `POST /auth/logout`

Privado. Sem corpo. Resposta `204`.

### `GET /me`

Privado. Resposta `200`:

```json
{ "id": 1, "nome": "Ana Silva", "username": "ana.silva" }
```

### `PATCH /me`

Privado. Edita o nome (2 a 120 caracteres). Resposta `200` com o usuário.

## Fase 4 — catálogo (implementado)

### `GET /plantas?busca=&pagina=&limite=`

Público. Busca por nome popular **ou** científico, sem diferenciar acento nem
caixa (`manjericao` encontra `Manjericão`). `pagina` começa em 1; `limite` de
1 a 50 (padrão 20).

```json
{
  "plantas": [
    {
      "id": 1,
      "nomePopular": "Manjericão",
      "nomeCientifico": "Ocimum basilicum",
      "perfilClimatico": "Tropical e subtropical, sensível a frio",
      "estacaoPreferida": "Primavera e verão",
      "umidadeSoloMin": 40,
      "umidadeSoloMax": 60,
      "fonte": "Curadoria Plantigia"
    }
  ],
  "total": 1,
  "pagina": 1,
  "limite": 20
}
```

### `GET /plantas/:id`

Público. Retorna a ficha completa, com `regioes`, `cuidados`, `temImagem` e os
campos de ciclo (`diasGerminacao`, `diasFloracao`, `diasAmadurecimento`).
`404 PLANTA_NAO_ENCONTRADA` quando não existe.

### `POST /plantas` · `PUT /plantas/:id` · `DELETE /plantas/:id`

Privados (curador). Corpo do POST/PUT:

```json
{
  "nomePopular": "Manjericão",
  "nomeCientifico": "Ocimum basilicum",
  "descricao": "Erva aromática anual...",
  "perfilClimatico": "Tropical e subtropical",
  "estacaoPreferida": "Primavera e verão",
  "umidadeSoloMin": 40,
  "umidadeSoloMax": 60,
  "diasGerminacao": 7,
  "diasFloracao": 60,
  "diasAmadurecimento": 45,
  "fonte": "Curadoria Plantigia",
  "regioes": ["Sudeste", "Nordeste"],
  "cuidados": [{ "tipo": "Rega", "descricao": "Regar 2 a 3 vezes por semana." }]
}
```

`POST` responde `201`, `PUT` responde `200` com a ficha completa e `DELETE`
responde `204`. Nome científico repetido → `409 NOME_CIENTIFICO_EM_USO`.
Quem pode alterar é definido por `CURADORES` no `.env` (lista de usernames);
vazio libera qualquer usuário autenticado.

### `GET /plantas/:id/imagem`

Público. Devolve o binário com o `Content-Type` original.
`404 IMAGEM_NAO_ENCONTRADA` quando a planta não tem imagem.

### `PUT /plantas/:id/imagem` · `DELETE /plantas/:id/imagem`

Privados (curador). Corpo do PUT:

```json
{ "imagemBase64": "/9j/4AAQSkZJRg..." }
```

Aceita JPEG, PNG e WebP até 1 MB (MIME validado pelo conteúdo). Resposta `200`
com `{ "mime": "image/png", "tamanho": 10166 }`.

## Fase 5 — identificação por imagem (implementado)

### `POST /identificar`

Privado. Corpo:

```json
{ "imagemBase64": "...", "organ": "leaf" }
```

`organ` é opcional (`auto`, `leaf`, `flower`, `fruit`, `bark`; padrão `auto`).
Aceita JPEG ou PNG até 5 MB. O resultado é cacheado por 24 h (hash da imagem),
então a mesma imagem não consome cota de novo.

```json
{
  "provedor": "plantnet",
  "cache": false,
  "aviso": null,
  "candidatos": [
    {
      "nomeCientifico": "Ocimum basilicum",
      "nomesPopulares": ["manjericão", "basílico"],
      "confianca": 0.93,
      "familia": "Lamiaceae",
      "genero": "Ocimum",
      "plantaId": 1,
      "nomePopularCatalogo": "Manjericão"
    }
  ]
}
```

`plantaId`/`nomePopularCatalogo` vêm preenchidos quando a espécie já existe no
catálogo. Sem correspondência na imagem: `200` com `candidatos: []` e `aviso`.
Sem chave configurada: `503 PROVEDOR_INDISPONIVEL`. Limite do provedor:
`429 LIMITE_PROVEDOR`.

## Fase 6 — clima (implementado)

### `GET /clima?lat=&lon=`

Público. Latitude de -90 a 90, longitude de -180 a 180. Cache de 30 min por
ponto (arredondado em 2 casas).

```json
{
  "provedor": "openweather",
  "cache": false,
  "local": { "nome": "Belo Horizonte", "pais": "BR", "latitude": -19.92, "longitude": -43.94 },
  "atual": {
    "temperatura": 24.3,
    "sensacaoTermica": 24.8,
    "umidade": 68,
    "descricao": "nublado",
    "icone": "04d",
    "ventoMs": 3.1,
    "chuvaMm1h": 0
  },
  "proximas": [
    { "em": "2026-11-30T00:00:00.000Z", "temperatura": 23.9,
      "probabilidadeChuva": 0.2, "descricao": "nuvens dispersas", "icone": "03n" }
  ],
  "probabilidadeChuvaMax24h": 0.6
}
```

Sem chave configurada: `503 PROVEDOR_INDISPONIVEL`.

## Fase 7 — plantas do usuário, sensores e recomendação (implementado)

Todas as rotas são privadas (Bearer).

### `GET /minhas-plantas`

Lista as plantas do usuário:

```json
{
  "plantas": [
    {
      "id": 3,
      "apelido": "Manjericão da janela",
      "criadoEm": "2026-11-30T00:00:00.000Z",
      "planta": { "id": 1, "nomePopular": "Manjericão", "nomeCientifico": "Ocimum basilicum" }
    }
  ]
}
```

### `POST /minhas-plantas`

```json
{ "plantaId": 1, "apelido": "Manjericão da janela" }
```

Resposta `201` com o item. `404 PLANTA_NAO_ENCONTRADA` se a planta não existe;
`409 APELIDO_EM_USO` se o apelido já é usado por este usuário.

### `DELETE /minhas-plantas/:id`

Remove da lista do usuário. `204` ou `404 PLANTA_NAO_ENCONTRADA`.

### `GET /dispositivos`

```json
{
  "dispositivos": [
    {
      "id": 1,
      "identificador": "ESP32-DEMO-01",
      "nome": "ESP32 (simulado)",
      "ultimaComunicacaoEm": "2026-11-30T00:10:00.000Z",
      "criadoEm": "2026-11-30T00:00:00.000Z"
    }
  ]
}
```

### `POST /dispositivos`

```json
{ "identificador": "ESP32-DEMO-01", "nome": "Horta da varanda" }
```

`identificador` de 3 a 64 caracteres (`A-Z a-z 0-9 . _ -`). Resposta `201`;
`409 DISPOSITIVO_EM_USO` se já existe.

### `DELETE /dispositivos/:id`

Remove o dispositivo e, em cascata, suas leituras. `204` ou
`404 DISPOSITIVO_NAO_ENCONTRADO`.

### `POST /dispositivos/:id/leituras`

```json
{
  "temperatura": 24.5,
  "umidadeAr": 63,
  "umidadeSolo": 38,
  "medidoEm": "2026-11-30T00:05:00.000Z",
  "plantaId": 1
}
```

`medidoEm` e `plantaId` são opcionais (padrão: agora e sem planta). Exige ao
menos uma medida. Faixas: temperatura -50 a 70 °C; umidades 0 a 100%.
Resposta `201` com a leitura gravada; atualiza `ultimaComunicacaoEm` do
dispositivo.

### `GET /plantas/:id/leituras?de=&ate=&limite=`

Histórico das leituras daquela planta nos dispositivos do usuário, em ordem
decrescente. `de`/`ate` em ISO-8601; `limite` de 1 a 200 (padrão 50).

```json
{ "leituras": [ { "id": 12, "temperatura": 24.5, "umidadeSolo": 38, "medidoEm": "..." } ], "limite": 50 }
```

### `GET /plantas/:id/recomendacao?lat=&lon=`

Cruza o perfil da planta, a última leitura do usuário e (opcionalmente) o
clima:

```json
{
  "planta": { "id": 1, "nomePopular": "Manjericão", "nomeCientifico": "Ocimum basilicum" },
  "acao": "REGAR",
  "motivos": ["Umidade do solo em 25%, abaixo do mínimo ideal (40%)."],
  "umidadeSoloAtual": 25,
  "faixaIdeal": { "min": 40, "max": 60 },
  "ultimaLeituraEm": "2026-11-30T00:05:00.000Z",
  "probabilidadeChuvaMax24h": 0.2,
  "clima": { "atual": { "temperatura": 24.3 }, "probabilidadeChuvaMax24h": 0.2, "cache": false },
  "avisoClima": null
}
```

Ações: `REGAR`, `MANTER`, `ESPERAR`, `SEM_DADOS`. Chuva ≥ 60% nas próximas
24 h ou chuva no momento muda `REGAR`/`SEM_DADOS` para `ESPERAR`. Falha do
provedor de clima não derruba a resposta: vem em `avisoClima`.

## Bridge MQTT (opcional)

Ativada quando `MQTT_URL` está definido (o pacote `mqtt` precisa estar
instalado). Tópico: `plantigia/<identificador>/leituras`.

```json
{ "temperatura": 24.5, "umidadeAr": 63, "umidadeSolo": 38, "plantaId": 1 }
```

O identificador pode vir do tópico ou do campo `dispositivo` no JSON. O
dispositivo precisa estar cadastrado; leituras inválidas são descartadas com
log.
