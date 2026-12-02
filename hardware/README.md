# Plantigia — sensor ESP32

Firmware em `esp32_plantigia/esp32_plantigia.ino`. O ESP32 lê a umidade do solo, a temperatura e a
umidade do ar a cada 10 minutos e envia para a API. As leituras aparecem no app, em
**Minhas plantas › (planta) › Umidade do solo**, e alimentam a recomendação de rega.

## Como funciona

```text
Sensores ──▶ ESP32 ──HTTP──▶ API Plantigia ──▶ Oracle ──▶ App Flutter
                 │                 │
                 │                 └─ GET /plantas/:id/recomendacao
                 └─ LED 1 acende quando a ação é REGAR
```

1. Liga o Wi-Fi e faz login na API com o usuário e a senha da conta do app.
2. Procura o dispositivo pelo identificador; se não existir, cadastra sozinho (`POST /dispositivos`).
3. A cada ciclo, lê os sensores e envia `POST /dispositivos/:id/leituras` com
   `temperatura`, `umidadeAr`, `umidadeSolo` e `plantaId`.
4. Pergunta a recomendação da planta e acende o **LED 1** se for `REGAR`. O **LED 2** pisca
   quando a leitura é enviada.
5. Serve uma página em `http://<ip-do-esp32>/` com a última leitura e o botão
   **Enviar leitura agora**.

Se o token expirar (401), ele entra de novo. Se o dispositivo for removido no app (404), ele cadastra de novo.

### MQTT (opcional)

Com `#define USAR_MQTT 1`, a leitura vai para o tópico `plantigia/<identificador>/leituras`.
Isso só funciona se o servidor da API tiver `MQTT_URL` configurado. Nesse modo o dispositivo
precisa estar cadastrado antes, pelo app, na tela **Sensores**. O modo HTTP funciona com o
servidor atual sem nenhuma configuração extra.

## Material

| Peça | Ligação no ESP32 |
|---|---|
| Sensor de umidade do solo capacitivo (v1.2 ou similar) | VCC → 3V3 · GND → GND · AOUT → **GPIO 34** |
| DHT22 (temperatura e umidade do ar) | VCC → 3V3 · GND → GND · DATA → **GPIO 4** (resistor de 10 kΩ entre DATA e 3V3 se o módulo não tiver) |
| LED 1 (precisa regar) | GPIO 12 → resistor 220 Ω → LED → GND |
| LED 2 (envio) | GPIO 13 → resistor 220 Ω → LED → GND |

Use um pino **ADC1** (GPIO 32 a 39) para o sensor de solo: os pinos ADC2 não funcionam com o
Wi-Fi ligado.

## Passo a passo

1. **Arduino IDE:** instale o suporte ao ESP32 (Gerenciador de placas › "esp32" da Espressif) e
   escolha a placa **ESP32 Dev Module**.
2. **Bibliotecas** (Gerenciar bibliotecas):
   - DHT sensor library (Adafruit) e Adafruit Unified Sensor
   - ArduinoJson (Benoit Blanchon), versão 7
   - PubSubClient (Nick O'Leary), só para o modo MQTT
3. **Configure** o bloco `CONFIGURAÇÃO` no topo do `.ino`:
   - `WIFI_SSID` e `WIFI_SENHA` (rede 2,4 GHz);
   - `API_USUARIO` e `API_SENHA`: a mesma conta que você usa no app;
   - `DISPOSITIVO_IDENTIFICADOR`: um nome único, ex. `ESP32-JULIA-01`;
   - `PLANTA_ID`: o id da espécie no catálogo (1 = Manjericão). A planta precisa estar em
     **Minhas plantas** para o gráfico aparecer no app.
4. **Calibre o sensor de solo:** abra o Monitor Serial (115200). Anote o valor `bruto` com o
   sensor no ar (seco) e dentro de um copo d'água (molhado), e coloque em `SOLO_SECO` e
   `SOLO_MOLHADO`.
5. **Envie** para a placa e acompanhe o Monitor Serial. Você deve ver `Login na API ok.`,
   `Dispositivo encontrado/cadastrado` e a primeira leitura.
6. **No app**, a tela **Sensores** mostra o dispositivo como *Online*, e a planta passa a ter
   leituras e recomendação.

Não suba para o GitHub o `.ino` com a senha do Wi-Fi e da API preenchidas.
