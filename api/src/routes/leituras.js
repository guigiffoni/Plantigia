'use strict';

const express = require('express');
const db = require('../db');
const plantas = require('../services/plantas');
const leituras = require('../services/leituras');
const recomendacao = require('../services/recomendacao');
const clima = require('../services/clima');
const { autenticar } = require('../middleware/auth');
const { responderErro, bancoIndisponivel, validacao } = require('../http');

const router = express.Router();

function inteiroPositivo(valor) {
  const n = Number.parseInt(valor, 10);
  return Number.isFinite(n) && n > 0 ? n : null;
}

function dataOuNula(valor) {
  if (valor === undefined || valor === null || valor === '') return null;
  const data = new Date(valor);
  return Number.isNaN(data.getTime()) ? undefined : data;
}

router.get('/plantas/:id/leituras', autenticar, async (req, res) => {
  const plantaId = inteiroPositivo(req.params.id);
  if (!plantaId) return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');

  const de = dataOuNula(req.query.de);
  const ate = dataOuNula(req.query.ate);
  const detalhes = [];
  if (de === undefined) detalhes.push({ campo: 'de', mensagem: 'Data inválida (use ISO-8601).' });
  if (ate === undefined) detalhes.push({ campo: 'ate', mensagem: 'Data inválida (use ISO-8601).' });
  if (detalhes.length > 0) return validacao(res, detalhes);

  const limite = Math.min(Math.max(inteiroPositivo(req.query.limite) || 50, 1), 200);

  try {
    const lista = await leituras.listarPorPlanta(req.usuario.ID, plantaId, { de, ate, limite });
    return res.status(200).json({ leituras: lista, limite });
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[leituras] erro ao listar:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível listar as leituras.');
  }
});

router.get('/plantas/:id/recomendacao', autenticar, async (req, res) => {
  const plantaId = inteiroPositivo(req.params.id);
  if (!plantaId) return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');

  try {
    const planta = await plantas.obter(plantaId);
    if (!planta) {
      return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');
    }

    const leitura = await leituras.ultimaPorPlanta(req.usuario.ID, plantaId);

    let dadosClima = null;
    let avisoClima = null;
    const lat = Number(req.query.lat);
    const lon = Number(req.query.lon);
    const temCoordenadas =
      req.query.lat !== undefined &&
      req.query.lon !== undefined &&
      Number.isFinite(lat) &&
      Number.isFinite(lon) &&
      lat >= -90 &&
      lat <= 90 &&
      lon >= -180 &&
      lon <= 180;

    if (temCoordenadas && clima.disponivel()) {
      try {
        dadosClima = await clima.obterClima(lat, lon);
      } catch (erro) {
        avisoClima =
          erro instanceof clima.ProvedorError
            ? erro.message
            : 'Não foi possível consultar o clima agora.';
      }
    }

    const avaliacao = recomendacao.avaliar({ planta, leitura, clima: dadosClima });

    return res.status(200).json({
      planta: {
        id: planta.id,
        nomePopular: planta.nomePopular,
        nomeCientifico: planta.nomeCientifico,
      },
      ...avaliacao,
      clima: dadosClima
        ? {
            atual: dadosClima.atual,
            probabilidadeChuvaMax24h: dadosClima.probabilidadeChuvaMax24h,
            cache: dadosClima.cache,
          }
        : null,
      avisoClima,
    });
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[recomendacao] erro:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível gerar a recomendação.');
  }
});

module.exports = router;
