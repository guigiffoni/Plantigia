'use strict';

const db = require('../db');

async function obter(chave) {
  const oracle = db.getOracle();
  const resultado = await db.executar(
    `SELECT payload
       FROM cache_externo
      WHERE chave = :chave
        AND expira_em > SYS_EXTRACT_UTC(SYSTIMESTAMP)`,
    { chave },
    oracle ? { fetchInfo: { PAYLOAD: { type: oracle.STRING } } } : {},
  );

  const linha = (resultado.rows || [])[0];
  if (!linha) return null;

  try {
    return JSON.parse(linha.PAYLOAD);
  } catch (_) {
    return null;
  }
}

async function salvar(chave, provedor, valor, minutos) {
  await db.executar(
    `MERGE INTO cache_externo destino
     USING (SELECT :chave AS chave FROM dual) origem
        ON (destino.chave = origem.chave)
      WHEN MATCHED THEN
        UPDATE SET destino.payload = :payload,
                   destino.provedor = :provedor,
                   destino.criado_em = SYS_EXTRACT_UTC(SYSTIMESTAMP),
                   destino.expira_em = SYS_EXTRACT_UTC(SYSTIMESTAMP) + NUMTODSINTERVAL(:minutos, 'MINUTE')
      WHEN NOT MATCHED THEN
        INSERT (chave, provedor, payload, expira_em)
        VALUES (:chave, :provedor, :payload, SYS_EXTRACT_UTC(SYSTIMESTAMP) + NUMTODSINTERVAL(:minutos, 'MINUTE'))`,
    { chave, provedor, payload: JSON.stringify(valor), minutos },
    { autoCommit: true },
  );
}

async function limparExpirados() {
  await db.executar(
    'DELETE FROM cache_externo WHERE expira_em <= SYS_EXTRACT_UTC(SYSTIMESTAMP)',
    {},
    { autoCommit: true },
  );
}

module.exports = { obter, salvar, limparExpirados };
