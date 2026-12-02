# Plantigia — app Flutter

App Android (11+) que consome a API Plantigia (`api/docs/api-contract.md`).

## Telas

| Aba / tela | O que faz | Rotas da API |
|---|---|---|
| Entrar / Criar conta | Sessão com token guardado no `flutter_secure_storage` | `POST /auth/login`, `POST /auth/registro` |
| **Início** | Clima do local atual, previsão das próximas horas e "suas plantas hoje" com a ação de rega de cada uma | `GET /clima`, `GET /minhas-plantas`, `GET /plantas/:id/recomendacao` |
| **Catálogo** | Busca paginada (ignora acento), funciona offline com SQLite | `GET /plantas` |
| Ficha da planta | Umidade ideal, ciclo, regiões, cuidados, imagem; botão "adicionar às minhas" | `GET /plantas/:id`, `GET /plantas/:id/imagem` |
| Curadoria (menu ⋮) | Cadastrar, editar, excluir, trocar/remover imagem | `POST/PUT/DELETE /plantas`, `PUT/DELETE /plantas/:id/imagem` |
| **Identificar** | Foto da câmera/galeria + parte da planta; candidatos com confiança e atalho para a ficha | `POST /identificar` |
| **Minhas plantas** | Coleção do usuário (deslize para remover) | `GET/POST/DELETE /minhas-plantas` |
| Detalhe da minha planta | Recomendação, última leitura, gráfico de umidade do solo com a faixa ideal, histórico, leitura manual | `GET /plantas/:id/recomendacao`, `GET /plantas/:id/leituras`, `POST /dispositivos/:id/leituras` |
| Sensores | ESP32 cadastrados, status online/offline, tópico MQTT | `GET/POST/DELETE /dispositivos` |
| **Perfil** | Editar nome, status da API, sair | `GET /me`, `PATCH /me`, `GET /health`, `POST /auth/logout` |

Erros seguem a tabela de `flutter-integration.md`: `401` limpa o token e volta ao login,
`409` aparece no próprio campo, `400 VALIDACAO` marca os campos pelo `details[].campo`,
`429`/`503` mostram aviso, e sem rede o catálogo cai para o SQLite.

## Como rodar

Requisitos: Flutter 3.24 ou mais novo.

```bash
cd app
flutter create . --platforms=android --org br.plantigia   # gera a pasta android/ (não mexe em lib/)
dart run tool/configurar_android.dart                    # permissões, HTTP liberado, minSdk 30
flutter pub get
flutter run --dart-define=API_BASE_URL=http://152.67.34.79:3001/api/v1
```

O script `configurar_android.dart` adiciona ao `AndroidManifest.xml` as permissões de internet
e localização e o `usesCleartextTraffic="true"` (necessário enquanto a API estiver em HTTP),
e fixa o `minSdk` em 30 (Android 11).

Sem `--dart-define`, o app usa `http://152.67.34.79:3001/api/v1`.
Se o usuário negar a localização, clima e recomendação usam Belo Horizonte como ponto padrão
(`lib/core/config.dart`).

## Estrutura

```
lib/
  core/      tema (paleta), cliente HTTP com token, erros, formatação
  data/      modelos, PlantigiaApi (todas as rotas), cache SQLite do catálogo
  state/     sessão (AuthController), localização, eventos entre telas
  widgets/   componentes comuns, gráfico de umidade, diálogos e bottom sheets
  screens/   telas
```

## Paleta

| Uso | Cor |
|---|---|
| Títulos, fundos escuros, cabeçalhos | `#14532D` |
| Rótulos, números, destaques, botões | `#1F8A4C` |
| Traços e detalhes sobre fundo escuro | `#84CC16` |
| Destaque sobre fundo claro | `#4D7C0F` |
| Fundo / painéis / bordas | `#F7FBF8` / `#E3F0E5` / `#D5E6D9` |
| Texto principal / secundário | `#1F2D24` / `#4B5F52` |
| Texto claro sobre escuro | `#D3EBDA` / `#A9CDB4` |
