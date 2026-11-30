'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const { comServidor } = require('../test-support/helpers');

function post(base, rota, corpo) {
  return fetch(`${base}/api/v1${rota}`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(corpo),
  });
}

test('registro valida nome, username e senha', comServidor(async (base) => {
  const resposta = await post(base, '/auth/registro', {
    nome: 'A',
    username: 'A B!',
    senha: '123',
  });
  assert.equal(resposta.status, 400);

  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'VALIDACAO');
  const campos = corpo.error.details.map((d) => d.campo).sort();
  assert.deepEqual(campos, ['nome', 'senha', 'username']);
}));

test('registro com payload válido e banco fora responde 503', comServidor(async (base) => {
  const resposta = await post(base, '/auth/registro', {
    nome: 'Teste da Silva',
    username: 'teste.silva',
    senha: 'senhaSegura123',
  });
  assert.equal(resposta.status, 503);

  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'BANCO_INDISPONIVEL');
}));

test('login exige username e senha', comServidor(async (base) => {
  const resposta = await post(base, '/auth/login', {});
  assert.equal(resposta.status, 400);

  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'VALIDACAO');
  assert.deepEqual(corpo.error.details.map((d) => d.campo).sort(), ['senha', 'username']);
}));

test('/me sem token responde 401 NAO_AUTENTICADO', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/me`);
  assert.equal(resposta.status, 401);

  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'NAO_AUTENTICADO');
}));

test('/me com token inválido e banco fora responde 503', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/me`, {
    headers: { authorization: 'Bearer token-qualquer' },
  });
  assert.equal(resposta.status, 503);

  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'BANCO_INDISPONIVEL');
}));
