'use strict';

const config = require('../config');
const leituras = require('./leituras');

let cliente = null;

function iniciar() {
  if (!config.mqtt.url) {
    console.log('[mqtt] desativado (MQTT_URL vazio).');
    return null;
  }

  let mqtt;
  try {
    mqtt = require('mqtt');
  } catch (erro) {
    console.warn('[mqtt] pacote "mqtt" não instalado; bridge desativada.');
    return null;
  }

  const topico = `${config.mqtt.prefixo}/+/leituras`;
  cliente = mqtt.connect(config.mqtt.url, { reconnectPeriod: 5000 });

  cliente.on('connect', () => {
    console.log(`[mqtt] conectado; assinando ${topico}`);
    cliente.subscribe(topico, { qos: 0 });
  });

  cliente.on('error', (erro) => {
    console.warn(`[mqtt] erro: ${erro.message}`);
  });

  cliente.on('message', async (topicoRecebido, payload) => {
    const partes = topicoRecebido.split('/');
    const identificadorTopico = partes.length >= 3 ? partes[1] : null;

    let corpo;
    try {
      corpo = JSON.parse(payload.toString('utf8'));
    } catch (_) {
      console.warn(`[mqtt] payload inválido em ${topicoRecebido}`);
      return;
    }

    const { detalhes, dados } = leituras.validarLeitura(corpo);
    if (detalhes.length > 0) {
      console.warn(`[mqtt] leitura inválida em ${topicoRecebido}:`, detalhes);
      return;
    }

    const identificador = corpo.dispositivo || identificadorTopico;
    if (!identificador) {
      console.warn(`[mqtt] sem identificador de dispositivo em ${topicoRecebido}`);
      return;
    }

    try {
      const resultado = await leituras.registrarPorIdentificador(identificador, dados);
      if (resultado.dispositivoNaoEncontrado) {
        console.warn(`[mqtt] dispositivo desconhecido: ${identificador}`);
        return;
      }
      if (resultado.plantaNaoEncontrada) {
        console.warn(`[mqtt] planta desconhecida em leitura de ${identificador}`);
        return;
      }
      console.log(`[mqtt] leitura gravada de ${identificador} (id ${resultado.leitura.id})`);
    } catch (erro) {
      console.warn(`[mqtt] falha ao gravar leitura: ${erro.message}`);
    }
  });

  return cliente;
}

function encerrar() {
  if (cliente) {
    try {
      cliente.end(true);
    } catch (_) {
      // já encerrado
    }
    cliente = null;
  }
}

module.exports = { iniciar, encerrar };
