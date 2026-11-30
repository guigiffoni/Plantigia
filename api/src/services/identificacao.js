'use strict';

const crypto = require('crypto');
const config = require('../config');
const cache = require('./cache');

const ORGAOS = new Set(['auto', 'leaf', 'flower', 'fruit', 'bark']);

class ProvedorError extends Error {
  constructor(code, message, statusHttp) {
    super(message);
    this.name = 'ProvedorError';
    this.code = code;
    this.statusHttp = statusHttp || 502;
  }
}

function disponivel() {
  return Boolean(config.identificacao.plantnetKey);
}

function normalizarCandidato(item) {
  const especie = item.species || {};
  return {
    nomeCientifico: especie.scientificNameWithoutAuthor || null,
    nomesPopulares: Array.isArray(especie.commonNames) ? especie.commonNames : [],
    confianca: Number(item.score || 0),
    familia: especie.family ? especie.family.scientificNameWithoutAuthor : null,
    genero: especie.genus ? especie.genus.scientificNameWithoutAuthor : null,
  };
}

async function chamarPlantNet(buffer, mime, organ) {
  const extensao = mime === 'image/png' ? 'png' : 'jpg';
  const form = new FormData();
  form.append('images', new Blob([buffer], { type: mime }), `planta.${extensao}`);
  if (organ && organ !== 'auto') form.append('organs', organ);

  const url =
    'https://my-api.plantnet.org/v2/identify/all' +
    `?api-key=${encodeURIComponent(config.identificacao.plantnetKey)}` +
    '&lang=pt&include-related-images=false';

  let resposta;
  try {
    resposta = await fetch(url, { method: 'POST', body: form });
  } catch (erro) {
    throw new ProvedorError('PROVEDOR_FALHOU', `Falha ao contatar o PlantNet: ${erro.message}`);
  }

  if (resposta.status === 404) {
    return { candidatos: [], aviso: 'Nenhuma espécie identificada na imagem.' };
  }
  if (resposta.status === 401 || resposta.status === 403) {
    throw new ProvedorError(
      'PROVEDOR_FALHOU',
      'Chave do PlantNet inválida ou sem permissão.',
      502,
    );
  }
  if (resposta.status === 413) {
    throw new ProvedorError('IMAGEM_GRANDE', 'A imagem excede o limite do PlantNet.', 400);
  }
  if (resposta.status === 429) {
    throw new ProvedorError(
      'LIMITE_PROVEDOR',
      'Limite de requisições do PlantNet atingido. Tente novamente mais tarde.',
      429,
    );
  }
  if (!resposta.ok) {
    throw new ProvedorError(
      'PROVEDOR_FALHOU',
      `PlantNet respondeu ${resposta.status}.`,
    );
  }

  const dados = await resposta.json();
  const candidatos = (dados.results || [])
    .slice(0, 5)
    .map(normalizarCandidato)
    .filter((c) => c.nomeCientifico);

  return { candidatos };
}

async function identificar({ buffer, mime, organ }) {
  const organFinal = ORGAOS.has(organ) ? organ : 'auto';
  const chave =
    'plantnet:' +
    crypto.createHash('sha256').update(buffer).digest('hex') +
    ':' +
    organFinal;

  const emCache = await cache.obter(chave);
  if (emCache) return { ...emCache, cache: true };

  const resultado = await chamarPlantNet(buffer, mime, organFinal);
  const resposta = { provedor: 'plantnet', ...resultado };

  await cache.salvar(
    chave,
    'plantnet',
    resposta,
    config.cacheIdentificacaoMinutos,
  );

  return { ...resposta, cache: false };
}

module.exports = { disponivel, identificar, ProvedorError, ORGAOS };
