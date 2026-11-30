'use strict';

const path = require('path');

try {
  require('dotenv').config({ path: path.join(__dirname, '..', '.env') });
} catch (_) {
  // dotenv é opcional em teste; variáveis de ambiente continuam válidas.
}

function numero(valor, padrao) {
  const n = Number(valor);
  return Number.isFinite(n) ? n : padrao;
}

const config = {
  port: numero(process.env.PORT, 3001),
  env: process.env.NODE_ENV || 'development',
  sessionTtlDays: numero(process.env.SESSION_TTL_DAYS, 30),
  bcryptCost: numero(process.env.BCRYPT_COST, 10),
  db: {
    user: process.env.DB_USER || '',
    password: process.env.DB_PASSWORD || '',
    connectString: process.env.DB_CONNECT_STRING || '',
    poolMin: numero(process.env.DB_POOL_MIN, 1),
    poolMax: numero(process.env.DB_POOL_MAX, 4),
  },
  identificacao: {
    plantnetKey: process.env.PLANTNET_API_KEY || '',
  },
  clima: {
    openWeatherKey: process.env.OPENWEATHER_API_KEY || '',
    cacheMinutos: numero(process.env.CACHE_CLIMA_MIN, 30),
  },
  cacheIdentificacaoMinutos: numero(process.env.CACHE_IDENTIFICACAO_MIN, 1440),
  curadores: (process.env.CURADORES || '')
    .split(',')
    .map((u) => u.trim().toLowerCase())
    .filter(Boolean),
  mqtt: {
    url: process.env.MQTT_URL || '',
    prefixo: process.env.MQTT_TOPIC_PREFIX || 'plantigia',
  },
};

module.exports = config;
