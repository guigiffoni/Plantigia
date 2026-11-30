'use strict';

const db = require('../db');
const dispositivos = require('./dispositivos');

function numeroOuNulo(valor) {
  if (valor === undefined || valor === null || valor === '') return null;
  const n = Number(valor);
  return Number.isFinite(n) ? n : NaN;
}

function validarLeitura(body) {
  const detalhes = [];
  const dados = {};

  dados.temperatura = numeroOuNulo(body.temperatura);
  if (
    Number.isNaN(dados.temperatura) ||
    (dados.temperatura !== null && (dados.temperatura < -50 || dados.temperatura > 70))
  ) {
    detalhes.push({ campo: 'temperatura', mensagem: 'Informe temperatura entre -50 e 70 °C.' });
  }

  for (const campo of ['umidadeAr', 'umidadeSolo']) {
    const valor = numeroOuNulo(body[campo]);
    if (Number.isNaN(valor) || (valor !== null && (valor < 0 || valor > 100))) {
      detalhes.push({ campo, mensagem: 'Informe um percentual entre 0 e 100.' });
    }
    dados[campo] = valor;
  }

  dados.medidoEm = null;
  if (body.medidoEm !== undefined && body.medidoEm !== null) {
    const data = new Date(body.medidoEm);
    if (Number.isNaN(data.getTime())) {
      detalhes.push({ campo: 'medidoEm', mensagem: 'Data inválida (use ISO-8601).' });
    } else {
      dados.medidoEm = data;
    }
  }

  dados.plantaId = numeroOuNulo(body.plantaId);
  if (Number.isNaN(dados.plantaId) || (dados.plantaId !== null && !Number.isInteger(dados.plantaId))) {
    detalhes.push({ campo: 'plantaId', mensagem: 'Informe um id de planta válido.' });
  }

  if (dados.temperatura === null && dados.umidadeAr === null && dados.umidadeSolo === null) {
    detalhes.push({ campo: 'leituras', mensagem: 'Informe ao menos uma medida.' });
  }

  return { detalhes, dados };
}

function leituraResposta(linha) {
  return {
    id: linha.ID,
    dispositivoId: linha.DISPOSITIVO_ID,
    plantaId: linha.PLANTA_ID,
    temperatura: linha.TEMPERATURA,
    umidadeAr: linha.UMIDADE_AR,
    umidadeSolo: linha.UMIDADE_SOLO,
    medidoEm: linha.MEDIDO_EM,
    recebidoEm: linha.RECEBIDO_EM,
  };
}

async function inserir(dispositivoId, dados) {
  const oracle = db.getOracle();
  await db.executar(
    `INSERT INTO leitura_sensor
       (dispositivo_id, planta_id, temperatura, umidade_ar, umidade_solo, medido_em)
     VALUES (:dispositivoId, :plantaId, :temperatura, :umidadeAr, :umidadeSolo, :medidoEm)`,
    {
      dispositivoId,
      plantaId: dados.plantaId ?? null,
      temperatura: dados.temperatura ?? null,
      umidadeAr: dados.umidadeAr ?? null,
      umidadeSolo: dados.umidadeSolo ?? null,
      medidoEm: { type: oracle.TIMESTAMP, val: dados.medidoEm || new Date() },
    },
    { autoCommit: true },
  );

  await db.executar(
    `UPDATE dispositivo
        SET ultima_comunicacao_em = SYS_EXTRACT_UTC(SYSTIMESTAMP)
      WHERE id = :dispositivoId`,
    { dispositivoId },
    { autoCommit: true },
  );

  const criada = await db.executar(
    `SELECT id, dispositivo_id, planta_id, temperatura, umidade_ar, umidade_solo,
            medido_em, recebido_em
       FROM leitura_sensor
      WHERE dispositivo_id = :dispositivoId
      ORDER BY id DESC
      FETCH FIRST 1 ROWS ONLY`,
    { dispositivoId },
  );
  return leituraResposta(criada.rows[0]);
}

async function registrarDoUsuario(usuarioId, dispositivoId, dados) {
  const dispositivo = await dispositivos.obterDoUsuario(usuarioId, dispositivoId);
  if (!dispositivo) return { dispositivoNaoEncontrado: true };

  if (dados.plantaId !== null) {
    const planta = await db.executar('SELECT id FROM planta WHERE id = :id', { id: dados.plantaId });
    if ((planta.rows || []).length === 0) return { plantaNaoEncontrada: true };
  }

  return { leitura: await inserir(dispositivoId, dados) };
}

async function registrarPorIdentificador(identificador, dados) {
  const dispositivo = await dispositivos.obterPorIdentificador(identificador);
  if (!dispositivo) return { dispositivoNaoEncontrado: true };

  if (dados.plantaId !== null) {
    const planta = await db.executar('SELECT id FROM planta WHERE id = :id', { id: dados.plantaId });
    if ((planta.rows || []).length === 0) return { plantaNaoEncontrada: true };
  }

  return { leitura: await inserir(dispositivo.ID, dados) };
}

async function listarPorPlanta(usuarioId, plantaId, { de, ate, limite }) {
  const filtros = [
    'l.planta_id = :plantaId',
    'd.usuario_id = :usuarioId',
  ];
  const binds = { plantaId, usuarioId, limite };

  if (de) {
    filtros.push('l.medido_em >= :de');
    binds.de = { type: db.getOracle().TIMESTAMP, val: de };
  }
  if (ate) {
    filtros.push('l.medido_em <= :ate');
    binds.ate = { type: db.getOracle().TIMESTAMP, val: ate };
  }

  const resultado = await db.executar(
    `SELECT l.id, l.dispositivo_id, l.planta_id, l.temperatura, l.umidade_ar,
            l.umidade_solo, l.medido_em, l.recebido_em
       FROM leitura_sensor l
       JOIN dispositivo d ON d.id = l.dispositivo_id
      WHERE ${filtros.join(' AND ')}
      ORDER BY l.medido_em DESC
      OFFSET 0 ROWS FETCH NEXT :limite ROWS ONLY`,
    binds,
  );

  return (resultado.rows || []).map(leituraResposta);
}

async function ultimaPorPlanta(usuarioId, plantaId) {
  const resultado = await db.executar(
    `SELECT l.id, l.dispositivo_id, l.planta_id, l.temperatura, l.umidade_ar,
            l.umidade_solo, l.medido_em, l.recebido_em
       FROM leitura_sensor l
       JOIN dispositivo d ON d.id = l.dispositivo_id
      WHERE l.planta_id = :plantaId
        AND d.usuario_id = :usuarioId
      ORDER BY l.medido_em DESC
      FETCH FIRST 1 ROWS ONLY`,
    { plantaId, usuarioId },
  );
  const linha = (resultado.rows || [])[0];
  return linha ? leituraResposta(linha) : null;
}

module.exports = {
  validarLeitura,
  registrarDoUsuario,
  registrarPorIdentificador,
  listarPorPlanta,
  ultimaPorPlanta,
};
