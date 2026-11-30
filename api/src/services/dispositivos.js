'use strict';

const db = require('../db');

function item(linha) {
  return {
    id: linha.ID,
    identificador: linha.IDENTIFICADOR,
    nome: linha.NOME,
    ultimaComunicacaoEm: linha.ULTIMA_COMUNICACAO_EM,
    criadoEm: linha.CRIADO_EM,
  };
}

async function listar(usuarioId) {
  const resultado = await db.executar(
    `SELECT id, identificador, nome, ultima_comunicacao_em, criado_em
       FROM dispositivo
      WHERE usuario_id = :usuarioId
      ORDER BY criado_em DESC`,
    { usuarioId },
  );
  return (resultado.rows || []).map(item);
}

async function criar(usuarioId, identificador, nome) {
  const existe = await db.executar(
    'SELECT id FROM dispositivo WHERE identificador = :identificador',
    { identificador },
  );
  if ((existe.rows || []).length > 0) return { conflito: true };

  await db.executar(
    `INSERT INTO dispositivo (usuario_id, identificador, nome)
     VALUES (:usuarioId, :identificador, :nome)`,
    { usuarioId, identificador, nome },
    { autoCommit: true },
  );

  const criado = await db.executar(
    `SELECT id, identificador, nome, ultima_comunicacao_em, criado_em
       FROM dispositivo
      WHERE identificador = :identificador`,
    { identificador },
  );
  return { item: item(criado.rows[0]) };
}

async function remover(usuarioId, id) {
  const resultado = await db.executar(
    'DELETE FROM dispositivo WHERE id = :id AND usuario_id = :usuarioId',
    { id, usuarioId },
    { autoCommit: true },
  );
  return resultado.rowsAffected > 0;
}

async function obterDoUsuario(usuarioId, id) {
  const resultado = await db.executar(
    `SELECT id, identificador, nome
       FROM dispositivo
      WHERE id = :id AND usuario_id = :usuarioId`,
    { id, usuarioId },
  );
  return (resultado.rows || [])[0] || null;
}

async function obterPorIdentificador(identificador) {
  const resultado = await db.executar(
    'SELECT id, identificador, usuario_id FROM dispositivo WHERE identificador = :identificador',
    { identificador },
  );
  return (resultado.rows || [])[0] || null;
}

module.exports = { listar, criar, remover, obterDoUsuario, obterPorIdentificador };
