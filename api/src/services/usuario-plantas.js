'use strict';

const db = require('../db');

function item(linha) {
  return {
    id: linha.ID,
    apelido: linha.APELIDO,
    criadoEm: linha.CRIADO_EM,
    planta: {
      id: linha.PLANTA_ID,
      nomePopular: linha.NOME_POPULAR,
      nomeCientifico: linha.NOME_CIENTIFICO,
    },
  };
}

async function listar(usuarioId) {
  const resultado = await db.executar(
    `SELECT up.id, up.apelido, up.criado_em,
            p.id AS planta_id, p.nome_popular, p.nome_cientifico
       FROM usuario_planta up
       JOIN planta p ON p.id = up.planta_id
      WHERE up.usuario_id = :usuarioId
      ORDER BY up.criado_em DESC`,
    { usuarioId },
  );
  return (resultado.rows || []).map(item);
}

async function adicionar(usuarioId, plantaId, apelido) {
  const planta = await db.executar('SELECT id FROM planta WHERE id = :plantaId', { plantaId });
  if ((planta.rows || []).length === 0) return { plantaNaoEncontrada: true };

  const repetido = await db.executar(
    'SELECT id FROM usuario_planta WHERE usuario_id = :usuarioId AND apelido = :apelido',
    { usuarioId, apelido },
  );
  if ((repetido.rows || []).length > 0) return { conflito: true };

  await db.executar(
    `INSERT INTO usuario_planta (usuario_id, planta_id, apelido)
     VALUES (:usuarioId, :plantaId, :apelido)`,
    { usuarioId, plantaId, apelido },
    { autoCommit: true },
  );

  const criado = await db.executar(
    `SELECT up.id, up.apelido, up.criado_em,
            p.id AS planta_id, p.nome_popular, p.nome_cientifico
       FROM usuario_planta up
       JOIN planta p ON p.id = up.planta_id
      WHERE up.usuario_id = :usuarioId AND up.apelido = :apelido`,
    { usuarioId, apelido },
  );
  return { item: item(criado.rows[0]) };
}

async function remover(usuarioId, id) {
  const resultado = await db.executar(
    'DELETE FROM usuario_planta WHERE id = :id AND usuario_id = :usuarioId',
    { id, usuarioId },
    { autoCommit: true },
  );
  return resultado.rowsAffected > 0;
}

async function pertence(usuarioId, plantaId) {
  const resultado = await db.executar(
    `SELECT id FROM usuario_planta
      WHERE usuario_id = :usuarioId AND planta_id = :plantaId
      FETCH FIRST 1 ROWS ONLY`,
    { usuarioId, plantaId },
  );
  return (resultado.rows || []).length > 0;
}

module.exports = { listar, adicionar, remover, pertence };
