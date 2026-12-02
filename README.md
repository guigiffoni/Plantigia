# Plantigia

Aplicativo para cuidar de plantas com **identificação por foto**, **catálogo de espécies**,
**previsão do tempo** e **sensores ESP32**. Ele cruza a umidade do solo medida pelo sensor com
a chance de chuva e diz ao usuário se deve **regar**, **manter** ou **esperar**.

Projeto da disciplina de Gerência de Projetos de Software.

## Equipe

| Integrante | Papel |
|---|---|
| Guilherme Amaral Giffoni ([@guigiffoni](https://github.com/guigiffoni)) | Gerente e DevOps |
| Julia Rodrigues da Silva ([@juliarodrigues1976-wq](https://github.com/juliarodrigues1976-wq)) | Desenvolvimento Móvel |
| Lucas Medeiros Bougleux ([@x1334super](https://github.com/x1334super)) | Desenvolvimento Móvel |
| Josué Tchykolamuenho ([@JosueProcopio](https://github.com/JosueProcopio)) | Hardware IoT |
| Luan Henrique Goiana de Melo ([@Arb-Luan](https://github.com/Arb-Luan)) | Hardware IoT |

## Arquitetura

```text
ESP32 (solo, ar, temperatura) ──MQTT──┐
                                      ▼
App Flutter ──HTTP/JSON──▶ API REST (Node.js) ──▶ Oracle
   │                          ├──▶ PlantNet      (identificação por foto)
   └─ SQLite (catálogo        └──▶ OpenWeather   (clima e chuva em 24 h)
      offline)
```

## Repositório

| Pasta | Conteúdo |
|---|---|
| [`api/`](api/) | API REST em Node.js + Express com banco Oracle. Contrato em [`api/docs/api-contract.md`](api/docs/api-contract.md) e [`openapi.yaml`](api/docs/openapi.yaml). |
| [`app/`](app/) | App Flutter para Android 11+: início com clima e rega, catálogo offline, identificação, minhas plantas, sensores e perfil. |
| [`hardware/`](hardware/) | Firmware do ESP32: lê solo, temperatura e umidade do ar e envia para a API. Ligações e passo a passo em [`hardware/README.md`](hardware/README.md). |
| [`docs/`](docs/) | Documentos de planejamento: Termo de Abertura, partes interessadas, ata, declaração de escopo, EAP e cronograma (ProjectLibre). |

## Como rodar

### API

```bash
cd api
# crie o .env com as credenciais do Oracle, PlantNet e OpenWeather (ver api/README.md)
npm install
npm run db:schema && npm run db:seed
npm start                 # http://localhost:3001/api/v1/health
```

Detalhes de banco, deploy na VPS e simulador de sensores em [`api/README.md`](api/README.md).

### App

Requer Flutter 3.24 ou mais novo.

```bash
cd app
flutter create . --platforms=android --org br.plantigia   # gera a pasta android/
dart run tool/configurar_android.dart                    # permissões e minSdk 30
flutter pub get
flutter run --dart-define=API_BASE_URL=http://152.67.34.79:3001/api/v1
```

Telas, rotas usadas e paleta em [`app/README.md`](app/README.md).

## Funcionalidades

- **Conta:** cadastro e login com sessão de 30 dias.
- **Catálogo:** busca por nome popular ou científico, sem acento; funciona offline com SQLite.
- **Identificação:** foto pela câmera ou galeria via PlantNet, com atalho para a ficha da espécie.
- **Clima:** temperatura, umidade, vento e chance de chuva no local do usuário.
- **Recomendação de rega:** `REGAR`, `MANTER`, `ESPERAR` ou `SEM_DADOS`, a partir da umidade do solo, da faixa ideal da espécie e da previsão.
- **Sensores:** cadastro de ESP32, leituras via MQTT ou manuais e histórico em gráfico.
- **Curadoria:** cadastro e edição de plantas e imagens do catálogo.

## Planejamento

| Marco | Data prevista |
|---|---|
| Escopo, arquitetura e protótipo | 27/09/2026 |
| App Flutter com cadastro, consulta e banco local | 11/10/2026 |
| Hardware ESP32 comunicando via MQTT | 01/11/2026 |
| Testes e correções | 08/11/2026 |
| Entrega final | 29/11/2026 |

Prazo estimado de 240 h (06/09 a 02/12/2026). Mais detalhes nos documentos em [`docs/`](docs/).

## Licença

[MIT](LICENSE)
