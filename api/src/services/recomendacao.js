'use strict';

/**
 * Regra de recomendação de rega.
 * Função pura para poder ser testada sem banco.
 */
function avaliar({ planta, leitura, clima }) {
  const faixa = {
    min: planta.umidadeSoloMin ?? null,
    max: planta.umidadeSoloMax ?? null,
  };
  const umidadeSoloAtual = leitura ? leitura.umidadeSolo : null;
  const motivos = [];
  let acao = 'SEM_DADOS';

  if (umidadeSoloAtual !== null && umidadeSoloAtual !== undefined) {
    if (faixa.min !== null && umidadeSoloAtual < faixa.min) {
      acao = 'REGAR';
      motivos.push(
        `Umidade do solo em ${umidadeSoloAtual}%, abaixo do mínimo ideal (${faixa.min}%).`,
      );
    } else if (faixa.max !== null && umidadeSoloAtual > faixa.max) {
      acao = 'ESPERAR';
      motivos.push(
        `Umidade do solo em ${umidadeSoloAtual}%, acima do máximo ideal (${faixa.max}%).`,
      );
    } else {
      acao = 'MANTER';
      motivos.push(`Umidade do solo em ${umidadeSoloAtual}% dentro da faixa ideal.`);
    }
  } else {
    motivos.push('Sem leitura recente de umidade do solo.');
  }

  const probabilidade = clima ? clima.probabilidadeChuvaMax24h : null;
  if (probabilidade !== null && probabilidade !== undefined && probabilidade >= 0.6) {
    motivos.push(
      `Probabilidade de chuva nas próximas 24 h: ${Math.round(probabilidade * 100)}%.`,
    );
    if (acao === 'REGAR' || acao === 'SEM_DADOS') acao = 'ESPERAR';
  }

  if (clima && clima.atual && Number(clima.atual.chuvaMm1h || 0) > 0) {
    motivos.push('Está chovendo agora segundo a API de clima.');
    if (acao === 'REGAR') acao = 'ESPERAR';
  }

  return {
    acao,
    motivos,
    umidadeSoloAtual: umidadeSoloAtual === undefined ? null : umidadeSoloAtual,
    faixaIdeal: faixa,
    ultimaLeituraEm: leitura ? leitura.medidoEm : null,
    probabilidadeChuvaMax24h: probabilidade === undefined ? null : probabilidade,
  };
}

module.exports = { avaliar };
