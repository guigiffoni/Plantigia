'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const { comServidor } = require('../test-support/helpers');

test('POST /identificar sem token responde 401', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/identificar`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ imagemBase64: 'abc' }),
  });
  assert.equal(resposta.status, 401);
  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'NAO_AUTENTICADO');
}));

test('GET /clima sem lat/lon responde 400 de validação', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/clima`);
  assert.equal(resposta.status, 400);
  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'VALIDACAO');
  assert.deepEqual(corpo.error.details.map((d) => d.campo).sort(), ['lat', 'lon']);
}));

test('GET /clima com coordenadas fora do intervalo responde 400', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/clima?lat=999&lon=-999`);
  assert.equal(resposta.status, 400);
  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'VALIDACAO');
}));
