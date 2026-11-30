'use strict';

const express = require('express');
const db = require('../db');
const config = require('../config');
const plantas = require('../services/plantas');
const { mimeDaImagem } = require('../imagem');
const { autenticar } = require('../middleware/auth');
const { responderErro, bancoIndisponivel, validacao } = require('../http');

const router = express.Router();

const MIMES_IMAGEM = new Set(['image/jpeg', 'image/png', 'image/webp']);
const LIMITE_IMAGEM_BYTES = 1024 * 1024;

function exigirCurador(req, res, next) {
  const lista = config.curadores;
  const username = String(req.usuario.USERNAME || '').toLowerCase();
  if (lista.length > 0 && !lista.includes(username)) {
    return responderErro(
      res,
      403,
      'SEM_PERMISSAO',
      'Somente curadores podem alterar o catálogo.',
    );
  }
  return next();
}

function idValido(valor) {
  const n = Number.parseInt(valor, 10);
  return Number.isFinite(n) && n > 0 ? n : null;
}

function texto(valor) {
  return valor === undefined || valor === null ? null : String(valor).trim();
}

function numeroOuNulo(valor) {
  if (valor === undefined || valor === null || valor === '') return null;
  const n = Number(valor);
  return Number.isFinite(n) ? n : NaN;
}

function validaPayload(body) {
  const detalhes = [];
  const dados = {};

  dados.nomePopular = texto(body.nomePopular);
  if (!dados.nomePopular || dados.nomePopular.length < 2 || dados.nomePopular.length > 160) {
    detalhes.push({
      campo: 'nomePopular',
      mensagem: 'Informe o nome popular entre 2 e 160 caracteres.',
    });
  }

  dados.nomeCientifico = texto(body.nomeCientifico);
  if (
    !dados.nomeCientifico ||
    dados.nomeCientifico.length < 2 ||
    dados.nomeCientifico.length > 200
  ) {
    detalhes.push({
      campo: 'nomeCientifico',
      mensagem: 'Informe o nome científico entre 2 e 200 caracteres.',
    });
  }

  dados.descricao = texto(body.descricao);
  if (dados.descricao && dados.descricao.length > 4000) {
    detalhes.push({ campo: 'descricao', mensagem: 'Máximo de 4000 caracteres.' });
  }

  dados.perfilClimatico = texto(body.perfilClimatico);
  if (dados.perfilClimatico && dados.perfilClimatico.length > 200) {
    detalhes.push({ campo: 'perfilClimatico', mensagem: 'Máximo de 200 caracteres.' });
  }

  dados.estacaoPreferida = texto(body.estacaoPreferida);
  if (dados.estacaoPreferida && dados.estacaoPreferida.length > 120) {
    detalhes.push({ campo: 'estacaoPreferida', mensagem: 'Máximo de 120 caracteres.' });
  }

  dados.fonte = texto(body.fonte);
  if (dados.fonte && dados.fonte.length > 60) {
    detalhes.push({ campo: 'fonte', mensagem: 'Máximo de 60 caracteres.' });
  }

  dados.umidadeSoloMin = numeroOuNulo(body.umidadeSoloMin);
  dados.umidadeSoloMax = numeroOuNulo(body.umidadeSoloMax);
  for (const campo of ['umidadeSoloMin', 'umidadeSoloMax']) {
    const valor = dados[campo];
    if (Number.isNaN(valor) || (valor !== null && (valor < 0 || valor > 100))) {
      detalhes.push({ campo, mensagem: 'Informe um percentual entre 0 e 100.' });
    }
  }
  if (
    typeof dados.umidadeSoloMin === 'number' &&
    typeof dados.umidadeSoloMax === 'number' &&
    dados.umidadeSoloMin > dados.umidadeSoloMax
  ) {
    detalhes.push({
      campo: 'umidadeSoloMin',
      mensagem: 'A umidade mínima não pode ser maior que a máxima.',
    });
  }

  for (const campo of ['diasGerminacao', 'diasFloracao', 'diasAmadurecimento']) {
    const valor = numeroOuNulo(body[campo]);
    if (Number.isNaN(valor) || (valor !== null && (!Number.isInteger(valor) || valor < 0))) {
      detalhes.push({ campo, mensagem: 'Informe um número inteiro de dias (>= 0).' });
    }
    dados[campo] = valor;
  }

  dados.regioes = [];
  if (body.regioes !== undefined && body.regioes !== null) {
    if (!Array.isArray(body.regioes)) {
      detalhes.push({ campo: 'regioes', mensagem: 'Envie uma lista de regiões.' });
    } else if (body.regioes.length > 30) {
      detalhes.push({ campo: 'regioes', mensagem: 'Máximo de 30 regiões.' });
    } else {
      const vistas = new Set();
      for (const item of body.regioes) {
        const regiao = texto(item);
        if (!regiao || regiao.length > 120) {
          detalhes.push({ campo: 'regioes', mensagem: 'Cada região deve ter até 120 caracteres.' });
          break;
        }
        if (!vistas.has(regiao)) {
          vistas.add(regiao);
          dados.regioes.push(regiao);
        }
      }
    }
  }

  dados.cuidados = [];
  if (body.cuidados !== undefined && body.cuidados !== null) {
    if (!Array.isArray(body.cuidados)) {
      detalhes.push({ campo: 'cuidados', mensagem: 'Envie uma lista de cuidados.' });
    } else if (body.cuidados.length > 30) {
      detalhes.push({ campo: 'cuidados', mensagem: 'Máximo de 30 cuidados.' });
    } else {
      for (const item of body.cuidados) {
        const tipo = texto(item && item.tipo);
        const descricao = texto(item && item.descricao);
        if (!tipo || tipo.length > 60 || !descricao || descricao.length > 1000) {
          detalhes.push({
            campo: 'cuidados',
            mensagem: 'Cada cuidado exige tipo (até 60) e descrição (até 1000).',
          });
          break;
        }
        dados.cuidados.push({ tipo, descricao });
      }
    }
  }

  return { detalhes, dados };
}

router.get('/plantas', async (req, res) => {
  try {
    const resultado = await plantas.buscar({
      busca: req.query.busca,
      pagina: req.query.pagina,
      limite: req.query.limite,
    });
    return res.status(200).json(resultado);
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[plantas] erro na busca:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível buscar plantas.');
  }
});

router.get('/plantas/:id', async (req, res) => {
  const id = idValido(req.params.id);
  if (!id) return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');

  try {
    const planta = await plantas.obter(id);
    if (!planta) {
      return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');
    }
    return res.status(200).json(planta);
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[plantas] erro no detalhe:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível carregar a planta.');
  }
});

router.get('/plantas/:id/imagem', async (req, res) => {
  const id = idValido(req.params.id);
  if (!id) return responderErro(res, 404, 'IMAGEM_NAO_ENCONTRADA', 'Imagem não encontrada.');

  try {
    const imagem = await plantas.obterImagem(id);
    if (!imagem) {
      return responderErro(res, 404, 'IMAGEM_NAO_ENCONTRADA', 'Imagem não encontrada.');
    }
    res.set('Content-Type', imagem.mime);
    res.set('Cache-Control', 'public, max-age=86400');
    return res.status(200).send(imagem.imagem);
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[plantas] erro na imagem:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível carregar a imagem.');
  }
});

router.post('/plantas', autenticar, exigirCurador, async (req, res) => {
  const { detalhes, dados } = validaPayload(req.body || {});
  if (detalhes.length > 0) return validacao(res, detalhes);

  try {
    const planta = await plantas.criar(dados);
    return res.status(201).json(planta);
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    if (erro.errorNum === 1 || String(erro.message).includes('ORA-00001')) {
      return responderErro(
        res,
        409,
        'NOME_CIENTIFICO_EM_USO',
        'Já existe uma planta com este nome científico.',
      );
    }
    console.error('[plantas] erro ao criar:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível criar a planta.');
  }
});

router.put('/plantas/:id', autenticar, exigirCurador, async (req, res) => {
  const id = idValido(req.params.id);
  if (!id) return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');

  const { detalhes, dados } = validaPayload(req.body || {});
  if (detalhes.length > 0) return validacao(res, detalhes);

  try {
    const planta = await plantas.atualizar(id, dados);
    if (!planta) {
      return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');
    }
    return res.status(200).json(planta);
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    if (erro.errorNum === 1 || String(erro.message).includes('ORA-00001')) {
      return responderErro(
        res,
        409,
        'NOME_CIENTIFICO_EM_USO',
        'Já existe uma planta com este nome científico.',
      );
    }
    console.error('[plantas] erro ao atualizar:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível atualizar a planta.');
  }
});

router.delete('/plantas/:id', autenticar, exigirCurador, async (req, res) => {
  const id = idValido(req.params.id);
  if (!id) return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');

  try {
    const removida = await plantas.remover(id);
    if (!removida) {
      return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');
    }
    return res.status(204).send();
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[plantas] erro ao remover:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível remover a planta.');
  }
});

router.put('/plantas/:id/imagem', autenticar, exigirCurador, async (req, res) => {
  const id = idValido(req.params.id);
  if (!id) return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');

  const body = req.body || {};
  if (typeof body.imagemBase64 !== 'string' || body.imagemBase64.length === 0) {
    return validacao(res, [{ campo: 'imagemBase64', mensagem: 'Envie a imagem em base64.' }]);
  }

  let buffer;
  try {
    buffer = Buffer.from(body.imagemBase64, 'base64');
  } catch (_) {
    return validacao(res, [{ campo: 'imagemBase64', mensagem: 'Base64 inválido.' }]);
  }

  if (buffer.length === 0 || buffer.length > LIMITE_IMAGEM_BYTES) {
    return validacao(res, [
      { campo: 'imagemBase64', mensagem: 'A imagem deve ter até 1 MB.' },
    ]);
  }

  const mime = mimeDaImagem(buffer);
  if (!mime || !MIMES_IMAGEM.has(mime)) {
    return validacao(res, [
      { campo: 'imagemBase64', mensagem: 'Formato aceito: JPEG, PNG ou WebP.' },
    ]);
  }

  try {
    const existe = await plantas.salvarImagem(id, mime, buffer);
    if (!existe) {
      return responderErro(res, 404, 'PLANTA_NAO_ENCONTRADA', 'Planta não encontrada.');
    }
    return res.status(200).json({ mime, tamanho: buffer.length });
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[plantas] erro ao salvar imagem:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível salvar a imagem.');
  }
});

router.delete('/plantas/:id/imagem', autenticar, exigirCurador, async (req, res) => {
  const id = idValido(req.params.id);
  if (!id) return responderErro(res, 404, 'IMAGEM_NAO_ENCONTRADA', 'Imagem não encontrada.');

  try {
    const removida = await plantas.removerImagem(id);
    if (!removida) {
      return responderErro(res, 404, 'IMAGEM_NAO_ENCONTRADA', 'Imagem não encontrada.');
    }
    return res.status(204).send();
  } catch (erro) {
    if (erro instanceof db.BancoIndisponivelError) return bancoIndisponivel(res);
    console.error('[plantas] erro ao remover imagem:', erro);
    return responderErro(res, 500, 'ERRO_INTERNO', 'Não foi possível remover a imagem.');
  }
});

module.exports = router;
