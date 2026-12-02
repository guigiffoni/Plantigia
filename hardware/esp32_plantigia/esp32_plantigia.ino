/*
 * Plantigia — firmware do sensor ESP32
 *
 * Lê umidade do solo (sensor capacitivo), temperatura e umidade do ar (DHT22)
 * e envia para a API do Plantigia. Também:
 *   - LED 1 (pino 12) acende quando a API recomenda REGAR a planta;
 *   - LED 2 (pino 13) pisca a cada leitura enviada com sucesso;
 *   - uma página web local (http://<ip-do-esp32>/) mostra a última leitura
 *     e tem um botão para enviar uma leitura na hora.
 *
 * Envio:
 *   - HTTP (padrão): faz login na API, acha/cadastra o dispositivo e chama
 *     POST /dispositivos/:id/leituras. Funciona com o servidor atual.
 *   - MQTT (opcional, USAR_MQTT 1): publica em plantigia/<identificador>/leituras.
 *     Só funciona se o servidor tiver MQTT_URL configurado.
 *
 * Bibliotecas (Arduino IDE › Gerenciar bibliotecas):
 *   - "DHT sensor library" (Adafruit) + "Adafruit Unified Sensor"
 *   - "ArduinoJson" (Benoit Blanchon), versão 7
 *   - "PubSubClient" (Nick O'Leary) — só se USAR_MQTT for 1
 */

#include <WiFi.h>
#include <WebServer.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include <DHT.h>

// ───────────────────────── CONFIGURAÇÃO ─────────────────────────

// Rede Wi-Fi (2,4 GHz)
const char* WIFI_SSID  = "SUA_REDE_WIFI";
const char* WIFI_SENHA = "SUA_SENHA_WIFI";

// API do Plantigia
const char* API_BASE    = "http://152.67.34.79:3001/api/v1";
const char* API_USUARIO = "seu.usuario";   // mesma conta usada no app
const char* API_SENHA   = "sua_senha";

// Dispositivo: o identificador aparece na tela Sensores do app
const char* DISPOSITIVO_IDENTIFICADOR = "ESP32-PLANTIGIA-01";
const char* DISPOSITIVO_NOME          = "Horta da varanda";

// Planta medida: id da espécie no catálogo (ex.: 1 = Manjericão). 0 = nenhuma.
const int PLANTA_ID = 1;

// Intervalo entre leituras
const unsigned long INTERVALO_MS = 10UL * 60UL * 1000UL;  // 10 minutos

// Pinos
const int PINO_DHT       = 4;   // dados do DHT22
const int PINO_SOLO      = 34;  // saída analógica do sensor de solo (use ADC1: 32 a 39)
const int PINO_LED_REGAR = 12;  // acionamento 1: acende quando a ação é REGAR
const int PINO_LED_ENVIO = 13;  // acionamento 2: pisca a cada envio

// Calibração do sensor de solo (leia os valores no Monitor Serial)
const int SOLO_SECO    = 3200;  // leitura com o sensor no ar / solo seco
const int SOLO_MOLHADO = 1300;  // leitura com o sensor dentro de um copo d'água

// MQTT opcional
#define USAR_MQTT 0
const char* MQTT_HOST  = "SEU_BROKER";  // ex.: broker.hivemq.com
const int   MQTT_PORTA = 1883;

// ────────────────────────────────────────────────────────────────

#if USAR_MQTT
#include <PubSubClient.h>
WiFiClient wifiCliente;
PubSubClient mqtt(wifiCliente);
#endif

DHT dht(PINO_DHT, DHT22);
WebServer servidor(80);

struct Leitura {
  float temperatura;   // NAN quando falhou
  float umidadeAr;     // NAN quando falhou
  float umidadeSolo;   // 0–100 %
  int   soloBruto;     // valor do ADC, para calibrar
};

String token = "";
int dispositivoId = 0;
Leitura ultimaLeitura = {NAN, NAN, NAN, 0};
String ultimoStatus = "Aguardando a primeira leitura";
String ultimaAcao = "—";
unsigned long ultimoEnvio = 0;
bool primeiraVez = true;

// ───────────────────────── Wi-Fi ─────────────────────────

void conectarWiFi() {
  if (WiFi.status() == WL_CONNECTED) return;
  Serial.print("Conectando ao Wi-Fi");
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_SENHA);
  int tentativas = 0;
  while (WiFi.status() != WL_CONNECTED && tentativas < 40) {
    delay(500);
    Serial.print(".");
    tentativas++;
  }
  Serial.println();
  if (WiFi.status() == WL_CONNECTED) {
    Serial.print("Conectado. IP: ");
    Serial.println(WiFi.localIP());
  } else {
    Serial.println("Não conectou ao Wi-Fi; tento de novo no próximo ciclo.");
  }
}

// ───────────────────────── HTTP com a API ─────────────────────────

// Faz a requisição e devolve o status HTTP (negativo = falha de rede).
int requisicao(const char* metodo, const String& caminho, const String& corpo, String& resposta) {
  HTTPClient http;
  http.begin(String(API_BASE) + caminho);
  http.setTimeout(15000);
  http.addHeader("Content-Type", "application/json");
  if (token.length() > 0) {
    http.addHeader("Authorization", "Bearer " + token);
  }
  int codigo = http.sendRequest(metodo, corpo);
  resposta = codigo > 0 ? http.getString() : "";
  http.end();
  return codigo;
}

bool fazerLogin() {
  JsonDocument doc;
  doc["username"] = API_USUARIO;
  doc["senha"] = API_SENHA;
  String corpo;
  serializeJson(doc, corpo);

  token = "";
  String resposta;
  int codigo = requisicao("POST", "/auth/login", corpo, resposta);
  if (codigo != 200) {
    Serial.printf("Login falhou (HTTP %d): %s\n", codigo, resposta.c_str());
    ultimoStatus = "Login na API falhou (HTTP " + String(codigo) + ")";
    return false;
  }
  JsonDocument r;
  if (deserializeJson(r, resposta)) return false;
  token = r["token"].as<String>();
  Serial.println("Login na API ok.");
  return token.length() > 0;
}

// Procura o dispositivo pelo identificador; se não existir, cadastra.
bool prepararDispositivo() {
  String resposta;
  int codigo = requisicao("GET", "/dispositivos", "", resposta);
  if (codigo == 200) {
    JsonDocument r;
    if (!deserializeJson(r, resposta)) {
      for (JsonObject d : r["dispositivos"].as<JsonArray>()) {
        if (String((const char*)d["identificador"]) == DISPOSITIVO_IDENTIFICADOR) {
          dispositivoId = d["id"].as<int>();
          Serial.printf("Dispositivo encontrado (id %d).\n", dispositivoId);
          return true;
        }
      }
    }
  }

  JsonDocument doc;
  doc["identificador"] = DISPOSITIVO_IDENTIFICADOR;
  doc["nome"] = DISPOSITIVO_NOME;
  String corpo;
  serializeJson(doc, corpo);
  codigo = requisicao("POST", "/dispositivos", corpo, resposta);
  if (codigo == 201) {
    JsonDocument r;
    if (!deserializeJson(r, resposta)) {
      dispositivoId = r["id"].as<int>();
      Serial.printf("Dispositivo cadastrado (id %d).\n", dispositivoId);
      return true;
    }
  }
  if (codigo == 409) {
    ultimoStatus = "Identificador já usado por outra conta";
  } else {
    ultimoStatus = "Não foi possível cadastrar o dispositivo (HTTP " + String(codigo) + ")";
  }
  Serial.println(ultimoStatus);
  return false;
}

bool garantirSessao() {
  if (token.length() == 0 && !fazerLogin()) return false;
  if (dispositivoId == 0 && !prepararDispositivo()) return false;
  return true;
}

String montarCorpo(const Leitura& l) {
  JsonDocument doc;
  if (!isnan(l.temperatura)) doc["temperatura"] = l.temperatura;
  if (!isnan(l.umidadeAr))   doc["umidadeAr"]   = l.umidadeAr;
  if (!isnan(l.umidadeSolo)) doc["umidadeSolo"] = l.umidadeSolo;
  if (PLANTA_ID > 0)         doc["plantaId"]    = PLANTA_ID;
  String corpo;
  serializeJson(doc, corpo);
  return corpo;
}

bool enviarPorHttp(const Leitura& l) {
  if (!garantirSessao()) return false;
  String caminho = "/dispositivos/" + String(dispositivoId) + "/leituras";
  String resposta;
  int codigo = requisicao("POST", caminho, montarCorpo(l), resposta);

  if (codigo == 401) {                 // token expirou: entra de novo e tenta uma vez
    token = "";
    if (!fazerLogin()) return false;
    codigo = requisicao("POST", caminho, montarCorpo(l), resposta);
  }
  if (codigo == 404) {                 // dispositivo removido no app: cadastra de novo
    dispositivoId = 0;
    if (!prepararDispositivo()) return false;
    caminho = "/dispositivos/" + String(dispositivoId) + "/leituras";
    codigo = requisicao("POST", caminho, montarCorpo(l), resposta);
  }
  if (codigo == 201) {
    ultimoStatus = "Leitura enviada por HTTP";
    return true;
  }
  ultimoStatus = "Envio falhou (HTTP " + String(codigo) + ")";
  Serial.printf("%s: %s\n", ultimoStatus.c_str(), resposta.c_str());
  return false;
}

// Pergunta à API se a planta precisa de rega e acende o LED 1.
void atualizarRecomendacao() {
  if (PLANTA_ID <= 0 || !garantirSessao()) return;
  String resposta;
  int codigo = requisicao("GET", "/plantas/" + String(PLANTA_ID) + "/recomendacao", "", resposta);
  if (codigo != 200) return;
  JsonDocument r;
  if (deserializeJson(r, resposta)) return;
  ultimaAcao = r["acao"].as<String>();
  digitalWrite(PINO_LED_REGAR, ultimaAcao == "REGAR" ? HIGH : LOW);
  Serial.println("Recomendação: " + ultimaAcao);
}

// ───────────────────────── MQTT (opcional) ─────────────────────────

#if USAR_MQTT
bool enviarPorMqtt(const Leitura& l) {
  if (!mqtt.connected()) {
    String clienteId = String("plantigia-") + DISPOSITIVO_IDENTIFICADOR;
    if (!mqtt.connect(clienteId.c_str())) {
      ultimoStatus = "MQTT não conectou (estado " + String(mqtt.state()) + ")";
      return false;
    }
  }
  String topico = String("plantigia/") + DISPOSITIVO_IDENTIFICADOR + "/leituras";
  bool ok = mqtt.publish(topico.c_str(), montarCorpo(l).c_str());
  ultimoStatus = ok ? "Leitura publicada por MQTT" : "Falha ao publicar no MQTT";
  return ok;
}
#endif

// ───────────────────────── Sensores ─────────────────────────

Leitura lerSensores() {
  Leitura l;
  l.temperatura = dht.readTemperature();
  l.umidadeAr = dht.readHumidity();

  long soma = 0;
  for (int i = 0; i < 10; i++) {
    soma += analogRead(PINO_SOLO);
    delay(10);
  }
  l.soloBruto = soma / 10;
  float pct = 100.0f * (SOLO_SECO - l.soloBruto) / (float)(SOLO_SECO - SOLO_MOLHADO);
  l.umidadeSolo = constrain(pct, 0.0f, 100.0f);

  Serial.printf("Solo: %.0f%% (bruto %d) | Temp: %.1f °C | Ar: %.0f%%\n",
                l.umidadeSolo, l.soloBruto, l.temperatura, l.umidadeAr);
  if (isnan(l.temperatura) || isnan(l.umidadeAr)) {
    Serial.println("Aviso: DHT22 não respondeu; enviando só a umidade do solo.");
  }
  return l;
}

void piscarEnvio() {
  for (int i = 0; i < 3; i++) {
    digitalWrite(PINO_LED_ENVIO, HIGH);
    delay(120);
    digitalWrite(PINO_LED_ENVIO, LOW);
    delay(120);
  }
}

void cicloDeLeitura() {
  conectarWiFi();
  if (WiFi.status() != WL_CONNECTED) {
    ultimoStatus = "Sem Wi-Fi";
    return;
  }
  ultimaLeitura = lerSensores();
#if USAR_MQTT
  bool ok = enviarPorMqtt(ultimaLeitura);
#else
  bool ok = enviarPorHttp(ultimaLeitura);
#endif
  if (ok) piscarEnvio();
  atualizarRecomendacao();
}

// ───────────────────────── Página local ─────────────────────────

String valor(float v, const char* sufixo, int casas) {
  return isnan(v) ? String("—") : String(v, casas) + sufixo;
}

String gerarHTML() {
  String html = "<!DOCTYPE html><html lang='pt-BR'><head><meta charset='utf-8'>";
  html += "<meta name='viewport' content='width=device-width, initial-scale=1.0'>";
  html += "<title>Plantigia · Sensor</title><style>";
  html += "body{font-family:Arial,sans-serif;margin:0;background:#F7FBF8;color:#1F2D24}";
  html += "header{background:#14532D;color:#fff;padding:20px}h1{margin:0;font-size:22px}";
  html += "header p{margin:4px 0 0;color:#A9CDB4}main{padding:20px}";
  html += ".card{background:#fff;border:1px solid #D5E6D9;border-radius:14px;padding:16px;margin-bottom:12px}";
  html += ".n{font-size:28px;font-weight:bold;color:#14532D}.r{color:#4B5F52;font-size:14px}";
  html += ".btn{display:inline-block;padding:12px 20px;background:#1F8A4C;color:#fff;text-decoration:none;border-radius:10px;font-weight:bold}";
  html += "</style></head><body><header><h1>Plantigia · Sensor</h1><p>";
  html += DISPOSITIVO_IDENTIFICADOR;
  html += "</p></header><main>";
  html += "<div class='card'><div class='n'>" + valor(ultimaLeitura.umidadeSolo, "%", 0) + "</div>";
  html += "<div class='r'>Umidade do solo (bruto " + String(ultimaLeitura.soloBruto) + ")</div></div>";
  html += "<div class='card'><div class='n'>" + valor(ultimaLeitura.temperatura, " °C", 1) + "</div>";
  html += "<div class='r'>Temperatura</div></div>";
  html += "<div class='card'><div class='n'>" + valor(ultimaLeitura.umidadeAr, "%", 0) + "</div>";
  html += "<div class='r'>Umidade do ar</div></div>";
  html += "<div class='card'><div class='r'>Recomendação da API: <b>" + ultimaAcao + "</b></div>";
  html += "<div class='r'>Status: " + ultimoStatus + "</div></div>";
  html += "<a class='btn' href='/enviar'>Enviar leitura agora</a>";
  html += "</main></body></html>";
  return html;
}

void handleRoot() {
  servidor.send(200, "text/html; charset=utf-8", gerarHTML());
}

void handleEnviar() {
  cicloDeLeitura();
  ultimoEnvio = millis();
  servidor.sendHeader("Location", "/");
  servidor.send(303);
}

void handleNotFound() {
  servidor.send(404, "text/plain; charset=utf-8", "Página não encontrada");
}

// ───────────────────────── setup / loop ─────────────────────────

void setup() {
  Serial.begin(115200);
  delay(200);
  Serial.println("\nPlantigia · sensor ESP32");

  pinMode(PINO_LED_REGAR, OUTPUT);
  pinMode(PINO_LED_ENVIO, OUTPUT);
  digitalWrite(PINO_LED_REGAR, LOW);
  digitalWrite(PINO_LED_ENVIO, LOW);
  analogReadResolution(12);
  dht.begin();

  conectarWiFi();

#if USAR_MQTT
  mqtt.setServer(MQTT_HOST, MQTT_PORTA);
#endif

  servidor.on("/", handleRoot);
  servidor.on("/enviar", handleEnviar);
  servidor.onNotFound(handleNotFound);
  servidor.begin();
  Serial.println("Página local: http://" + WiFi.localIP().toString() + "/");
}

void loop() {
  servidor.handleClient();
#if USAR_MQTT
  mqtt.loop();
#endif
  if (primeiraVez || millis() - ultimoEnvio >= INTERVALO_MS) {
    primeiraVez = false;
    ultimoEnvio = millis();
    cicloDeLeitura();
  }
  delay(10);
}
