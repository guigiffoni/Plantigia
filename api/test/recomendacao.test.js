'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const { avaliar } = require('../src/services/recomendacao');

const planta = {
  umidadeSoloMin: 40,
  umidadeSoloMax: 60,
};

test('solo abaixo do mínimo recomenda REGAR', () => {
  const r = avaliar({ planta, leitura: { umidadeSolo: 25, medidoEm: '2026-11-29T12:00:00Z' }, clima: null });
  assert.equal(r.acao, 'REGAR');
  assert.equal(r.umidadeSoloAtual, 25);
});

test('solo na faixa recomenda MANTER', () => {
  const r = avaliar({ planta, leitura: { umidadeSolo: 50, medidoEm: '2026-11-29T12:00:00Z' }, clima: null });
  assert.equal(r.acao, 'MANTER');
});

test('solo acima do máximo recomenda ESPERAR', () => {
  const r = avaliar({ planta, leitura: { umidadeSolo: 80, medidoEm: '2026-11-29T12:00:00Z' }, clima: null });
  assert.equal(r.acao, 'ESPERAR');
});

test('chuva prevista sobrepõe REGAR', () => {
  const r = avaliar({
    planta,
    leitura: { umidadeSolo: 20, medidoEm: '2026-11-29T12:00:00Z' },
    clima: { probabilidadeChuvaMax24h: 0.8, atual: { chuvaMm1h: 0 } },
  });
  assert.equal(r.acao, 'ESPERAR');
  assert.ok(r.motivos.some((m) => m.includes('Probabilidade de chuva')));
});

test('sem leitura e sem clima fica SEM_DADOS', () => {
  const r = avaliar({ planta, leitura: null, clima: null });
  assert.equal(r.acao, 'SEM_DADOS');
  assert.equal(r.umidadeSoloAtual, null);
});

test('sem leitura mas com chuva forte recomenda ESPERAR', () => {
  const r = avaliar({
    planta,
    leitura: null,
    clima: { probabilidadeChuvaMax24h: 0.9, atual: { chuvaMm1h: 1.2 } },
  });
  assert.equal(r.acao, 'ESPERAR');
});
