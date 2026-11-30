'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const { comServidor } = require('../test-support/helpers');
const { normalizarTexto } = require('../src/services/plantas');

test('normalizarTexto remove acentos e caixa', () => {
  assert.equal(normalizarTexto('Manjericão'), 'MANJERICAO');
  assert.equal(normalizarTexto('  Açaí  '), 'ACAI');
  assert.equal(normalizarTexto('Nephrolepis exaltata'), 'NEPHROLEPIS EXALTATA');
  assert.equal(normalizarTexto(null), '');
});

test('GET /plantas sem banco responde 503', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/plantas`);
  assert.equal(resposta.status, 503);

  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'BANCO_INDISPONIVEL');
}));

test('POST /plantas sem token responde 401', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/plantas`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ nomePopular: 'Teste', nomeCientifico: 'Testus testus' }),
  });
  assert.equal(resposta.status, 401);

  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'NAO_AUTENTICADO');
}));

test('GET /plantas/:id inexistente sem banco responde 503', comServidor(async (base) => {
  const resposta = await fetch(`${base}/api/v1/plantas/999`);
  assert.equal(resposta.status, 503);
  const corpo = await resposta.json();
  assert.equal(corpo.error.code, 'BANCO_INDISPONIVEL');
}));
