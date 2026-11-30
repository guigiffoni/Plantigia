'use strict';

const express = require('express');
const db = require('../db');
const clima = require('../services/clima');
const { responderErro, bancoIndisponivel, validacao } = require('../http');

const router = express.Router();

function numero(valor) {
  if (valor === undefined || valor === null || valor === '') return null;
  const n = Number(valor);
  return Number.isFinite(n) ? n : NaN;
}

router.get('/clima', async (req, res) => {
  const lat = numero(req.query.lat);
  const lon = numero(req.query.lon);

  const detalhes = [];
  if (lat === null || Number.isNaN(lat) || lat < -90 || lat > 90) {
    detalhes.push({ campo: 'lat', mensagem: 'Informe uma latitude entre -90 e 90.' });
  }
  if (lon === null || Number.isNaN(lon) || lon < -180 || lon > 180) {
    detalhes.push({ campo: 'lon', mensagem: 'Informe uma longitude entre -180 e 180.' });
  }
  if (detalhes.length > 0) return validacao(res, detalhes);

  if (!clima.disponivel()) {
    return responderErro(
      res,
      503,
      'PROVEDOR_INDISPONIVEL',
      'OpenWeather não está configurado (OPENWEATHER_API_KEY).',
    );
  }

  try {
    const resultado = await clima.obterClima(lat, lon);
    return res.status(200).json(resultado);
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    if (erro instanceof clima.ProvedorError) {
      return responderErro(res, erro.statusHttp, erro.code, erro.message);
    }
    console.error('[clima] erro:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível obter o clima.');
  }
});

module.exports = router;
