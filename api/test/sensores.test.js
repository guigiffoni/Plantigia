'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const { comServidor } = require('../test-support/helpers');

const rotasPrivadas = [
  ['GET', '/minhas-plantas'],
  ['GET', '/dispositivos'],
  ['GET', '/plantas/1/leituras'],
  ['GET', '/plantas/1/recomendacao'],
];

for (const [metodo, rota] of rotasPrivadas) {
  test(`${metodo} ${rota} sem token responde 401`, comServidor(async (base) => {
    const resposta = await fetch(`${base}/api/v1${rota}`, { method: metodo });
    assert.equal(resposta.status, 401);
    const corpo = await resposta.json();
    assert.equal(corpo.error.code, 'NAO_AUTENTICADO');
  }));
}

test('GET /plantas/abc/leituras com token ausente prioriza 401', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/plantas/abc/leituras`);
  assert.equal(resposta.status, 401);
}));
