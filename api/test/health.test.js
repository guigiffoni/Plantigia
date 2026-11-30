'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const { comServidor } = require('../test-support/helpers');

test('GET /api/v1/health responde 200 com estado do banco', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/health`);
  assert.equal(resposta.status, 200);

  const corpo = await resposta.json();
  assert.equal(corpo.status, 'ok');
  assert.ok(['available', 'unavailable'].includes(corpo.db));
  assert.ok(!Number.isNaN(Date.parse(corpo.timestamp)));
}));

test('rota inexistente responde 404 com envelope de erro', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/inexistente`);
  assert.equal(resposta.status, 404);

  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'NAO_ENCONTRADO');
  assert.equal(typeof corpo.error.message, 'string');
}));
