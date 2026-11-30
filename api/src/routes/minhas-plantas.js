'use strict';

const express = require('express');
const db = require('../db');
const usuarioPlantas = require('../services/usuario-plantas');
const { autenticar } = require('../middleware/auth');
const { responderErro, bancoIndisponivel, validacao } = require('../http');

const router = express.Router();

function inteiroPositivo(valor) {
  const n = Number.parseInt(valor, 10);
  return Number.isFinite(n) && n > 0 ? n : null;
}

router.get('/minhas-plantas', autenticar, async (req, res) => {
  try {
    const lista = await usuarioPlantas.listar(req.usuario.ID);
    return res.status(200).json({ plantas: lista });
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[minhas-plantas] erro ao listar:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível listar suas plantas.');
  }
});

router.post('/minhas-plantas', autenticar, async (req, res) => {
  const body = req.body || {};
  const plantaId = inteiroPositivo(body.plantaId);
  const apelido = String(body.apelido || '').trim();
  const detalhes = [];

  if (!plantaId) detalhes.push({ campo: 'plantaId', mensagem: 'Informe uma planta válida.' });
  if (apelido.length < 1 || apelido.length > 80) {
    detalhes.push({ campo: 'apelido', mensagem: 'Informe um apelido de 1 a 80 caracteres.' });
  }
  if (detalhes.length > 0) return validacao(res, detalhes);

  try {
    const resultado = await usuarioPlantas.adicionar(req.usuario.ID, plantaId, apelido);
    if (resultado.plantaNaoEncontrada) {
      return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');
    }
    if (resultado.conflito) {
      return responderErro(res, 409, 'APELIDO_EM_USO', 'Você já usa este apelido.');
    }
    return res.status(201).json(resultado.item);
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    if (erro.errorNum === 1 || String(erro.message).includes('ORA-00001')) {
      return responderErro(res, 409, 'APELIDO_EM_USO', 'Você já usa este apelido.');
    }
    console.error('[minhas-plantas] erro ao adicionar:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível adicionar a planta.');
  }
});

router.delete('/minhas-plantas/:id', autenticar, async (req, res) => {
  const id = inteiroPositivo(req.params.id);
  if (!id) {
    return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada na sua lista.');
  }

  try {
    const removida = await usuarioPlantas.remover(req.usuario.ID, id);
    if (!removida) {
      return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada na sua lista.');
    }
    return res.status(204).send();
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[minhas-plantas] erro ao remover:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível remover a planta.');
  }
});

module.exports = router;
