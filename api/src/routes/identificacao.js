'use strict';

const express = require('express');
const db = require('../db');
const config = require('../config');
const identificacao = require('../services/identificacao');
const { autenticar } = require('../middleware/auth');
const { mimeDaImagem } = require('../imagem');
const { responderErro, bancoIndisponivel, validacao } = require('../http');

const router = express.Router();

const LIMITE_IMAGEM_BYTES = 5 * 1024 * 1024;
const MIMES_ACEITOS = new Set(['image/jpeg', 'image/png']);

router.post('/identificar', autenticar, async (req, res) => {
  if (!identificacao.disponivel()) {
    return responderErro(
      res,
      503,
      'PROVEDOR_INDISPONIVEL',
      'PlantNet não está configurado (PLANTNET_API_KEY).',
    );
  }

  const body = req.body || {};
  if (typeof body.imagemBase64 !== 'string' || body.imagemBase64.length === 0) {
    return validacao(res, [{ campo: 'imagemBase64', mensagem: 'Envie a imagem em base64.' }]);
  }

  const buffer = Buffer.from(body.imagemBase64, 'base64');
  if (buffer.length === 0) {
    return validacao(res, [{ campo: 'imagemBase64', mensagem: 'Base64 inválido.' }]);
  }
  if (buffer.length > LIMITE_IMAGEM_BYTES) {
    return validacao(res, [{ campo: 'imagemBase64', mensagem: 'A imagem deve ter até 5 MB.' }]);
  }

  const mime = mimeDaImagem(buffer);
  if (!mime || !MIMES_ACEITOS.has(mime)) {
    return validacao(res, [
      { campo: 'imagemBase64', mensagem: 'Formato aceito: JPEG ou PNG.' },
    ]);
  }

  try {
    const resultado = await identificacao.identificar({
      buffer,
      mime,
      organ: body.organ,
    });

    // Enriquece os candidatos com a planta correspondente no catálogo.
    const candidatos = [];
    for (const candidato of resultado.candidatos) {
      const encontrada = await db.executar(
        'SELECT id, nome_popular FROM planta WHERE UPPER(nome_cientifico) = :nome',
        { nome: String(candidato.nomeCientifico || '').toUpperCase() },
      );
      const linha = (encontrada.rows || [])[0];
      candidatos.push({
        ...candidato,
        plantaId: linha ? linha.ID : null,
        nomePopularCatalogo: linha ? linha.NOME_POPULAR : null,
      });
    }

    return res.status(200).json({
      provedor: resultado.provedor,
      cache: resultado.cache,
      aviso: resultado.aviso || null,
      candidatos,
    });
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    if (erro instanceof identificacao.ProvedorError) {
      return responderErro(res, erro.statusHttp, erro.code, erro.message);
    }
    console.error('[identificar] erro:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível identificar a planta.');
  }
});

module.exports = router;
