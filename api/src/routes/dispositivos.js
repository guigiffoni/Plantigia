'use strict';

const express = require('express');
const db = require('../db');
const dispositivos = require('../services/dispositivos');
const leituras = require('../services/leituras');
const { autenticar } = require('../middleware/auth');
const { responderErro, bancoIndisponivel, validacao } = require('../http');

const router = express.Router();

function inteiroPositivo(valor) {
  const n = Number.parseInt(valor, 10);
  return Number.isFinite(n) && n > 0 ? n : null;
}

router.get('/dispositivos', autenticar, async (req, res) => {
  try {
    const lista = await dispositivos.listar(req.usuario.ID);
    return res.status(200).json({ dispositivos: lista });
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[dispositivos] erro ao listar:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível listar os dispositivos.');
  }
});

router.post('/dispositivos', autenticar, async (req, res) => {
  const body = req.body || {};
  const identificador = String(body.identificador || '').trim();
  const nome = body.nome === undefined || body.nome === null ? null : String(body.nome).trim();

  const detalhes = [];
  if (!/^[A-Za-z0-9._-]{3,64}$/.test(identificador)) {
    detalhes.push({
      campo: 'identificador',
      mensagem: 'Use de 3 a 64 caracteres: letras, números, ponto, hífen ou sublinhado.',
    });
  }
  if (nome !== null && nome.length > 80) {
    detalhes.push({ campo: 'nome', mensagem: 'Nome com até 80 caracteres.' });
  }
  if (detalhes.length > 0) return validacao(res, detalhes);

  try {
    const resultado = await dispositivos.criar(req.usuario.ID, identificador, nome);
    if (resultado.conflito) {
      return responderErro(res, 409, 'DISPOSITIVO_EM_USO', 'Este identificador já está cadastrado.');
    }
    return res.status(201).json(resultado.item);
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    if (erro.errorNum === 1 || String(erro.message).includes('ORA-00001')) {
      return responderErro(res, 409, 'DISPOSITIVO_EM_USO', 'Este identificador já está cadastrado.');
    }
    console.error('[dispositivos] erro ao criar:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível cadastrar o dispositivo.');
  }
});

router.delete('/dispositivos/:id', autenticar, async (req, res) => {
  const id = inteiroPositivo(req.params.id);
  if (!id) return responderErro(res, 404, 'DISPOSITIVO_NAO_ENCONTRADO', 'Dispositivo não encontrado.');

  try {
    const removido = await dispositivos.remover(req.usuario.ID, id);
    if (!removido) {
      return responderErro(res, 404, 'DISPOSITIVO_NAO_ENCONTRADO', 'Dispositivo não encontrado.');
    }
    return res.status(204).send();
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[dispositivos] erro ao remover:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível remover o dispositivo.');
  }
});

router.post('/dispositivos/:id/leituras', autenticar, async (req, res) => {
  const dispositivoId = inteiroPositivo(req.params.id);
  if (!dispositivoId) {
    return responderErro(res, 404, 'DISPOSITIVO_NAO_ENCONTRADO', 'Dispositivo não encontrado.');
  }

  const { detalhes, dados } = leituras.validarLeitura(req.body || {});
  if (detalhes.length > 0) return validacao(res, detalhes);

  try {
    const resultado = await leituras.registrarDoUsuario(
      req.usuario.ID,
      dispositivoId,
      dados,
    );
    if (resultado.dispositivoNaoEncontrado) {
      return responderErro(res, 404, 'DISPOSITIVO_NAO_ENCONTRADO', 'Dispositivo não encontrado.');
    }
    if (resultado.plantaNaoEncontrada) {
      return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');
    }
    return res.status(201).json(resultado.leitura);
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[dispositivos] erro ao registrar leitura:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível registrar a leitura.');
  }
});

module.exports = router;
