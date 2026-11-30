'use strict';

const config = require('../config');
const cache = require('./cache');

const URL_ATUAL = 'https://api.openweathermap.org/data/2.5/weather';
const URL_PREVISAO = 'https://api.openweathermap.org/data/2.5/forecast';

class ProvedorError extends Error {
  constructor(code, message, statusHttp) {
    super(message);
    this.name = 'ProvedorError';
    this.code = code;
    this.statusHttp = statusHttp || 502;
  }
}

function disponivel() {
  return Boolean(config.clima.openWeatherKey);
}

function chaveCache(lat, lon) {
  return `clima:${Number(lat).toFixed(2)},${Number(lon).toFixed(2)}`;
}

async function chamar(url, parametros) {
  const query = new URLSearchParams({
    ...parametros,
    appid: config.clima.openWeatherKey,
    units: 'metric',
    lang: 'pt_br',
  });

  let resposta;
  try {
    resposta = await fetch(`${url}?${query.toString()}`);
  } catch (erro) {
    throw new ProvedorError('PROVEDOR_FALHOU', `Falha ao contatar o OpenWeather: ${erro.message}`);
  }

  if (resposta.status === 401) {
    throw new ProvedorError('PROVEDOR_FALHOU', 'Chave do OpenWeather inválida.', 502);
  }
  if (resposta.status === 429) {
    throw new ProvedorError(
      'LIMITE_PROVEDOR',
      'Limite de requisições do OpenWeather atingido.',
      429,
    );
  }
  if (!resposta.ok) {
    throw new ProvedorError('PROVEDOR_FALHOU', `OpenWeather respondeu ${resposta.status}.`);
  }

  return resposta.json();
}

function normalizarAtual(dados) {
  const clima = (dados.weather || [])[0] || {};
  return {
    temperatura: dados.main ? dados.main.temp : null,
    sensacaoTermica: dados.main ? dados.main.feels_like : null,
    umidade: dados.main ? dados.main.humidity : null,
    pressao: dados.main ? dados.main.pressure : null,
    descricao: clima.description || null,
    icone: clima.icon || null,
    ventoMs: dados.wind ? dados.wind.speed : null,
    chuvaMm1h: dados.rain ? dados.rain['1h'] || 0 : 0,
    nascerDoSol: dados.sys ? new Date(dados.sys.sunrise * 1000).toISOString() : null,
    porDoSol: dados.sys ? new Date(dados.sys.sunset * 1000).toISOString() : null,
  };
}

function normalizarPrevisao(dados) {
  const proximas = (dados.list || []).slice(0, 8).map((item) => {
    const clima = (item.weather || [])[0] || {};
    return {
      em: new Date(item.dt * 1000).toISOString(),
      temperatura: item.main ? item.main.temp : null,
      probabilidadeChuva: Number(item.pop || 0),
      descricao: clima.description || null,
      icone: clima.icon || null,
    };
  });

  return {
    proximas,
    probabilidadeChuvaMax24h: proximas.reduce(
      (maior, item) => Math.max(maior, item.probabilidadeChuva),
      0,
    ),
  };
}

async function obterClima(lat, lon) {
  const chave = chaveCache(lat, lon);
  const emCache = await cache.obter(chave);
  if (emCache) return { ...emCache, cache: true };

  const [atual, previsao] = await Promise.all([
    chamar(URL_ATUAL, { lat, lon }),
    chamar(URL_PREVISAO, { lat, lon, cnt: '8' }),
  ]);

  const resultado = {
    provedor: 'openweather',
    local: {
      nome: atual.name || null,
      pais: atual.sys ? atual.sys.country : null,
      latitude: Number(lat),
      longitude: Number(lon),
    },
    atual: normalizarAtual(atual),
    ...normalizarPrevisao(previsao),
  };

  await cache.salvar(chave, 'openweather', resultado, config.clima.cacheMinutos);
  return { ...resultado, cache: false };
}

module.exports = { disponivel, obterClima, ProvedorError };
