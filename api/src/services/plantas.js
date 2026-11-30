'use strict';

const ORACLE_DB = require('../db');

// Converte texto para busca sem acento e em maiúsculas.
// A mesma normalização é feita no SQL via TRANSLATE, permitindo que
// "manjericao" encontre "Manjericão".
const ACENTOS = 'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
const SEM_ACENTO = 'AAAAAEEEEIIIIOOOOOUUUUC';

const EXPRESSAO_NORMALIZADA = (coluna) =>
  `TRANSLATE(UPPER(${coluna}), '${ACENTOS}', '${SEM_ACENTO}')`;

function normalizarTexto(valor) {
  return String(valor || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toUpperCase()
    .trim();
}

function escaparLike(texto) {
  return texto.replace(/\\/g, '\\\\').replace(/%/g, '\\%').replace(/_/g, '\\_');
}

function paginaValida(valor, padrao) {
  const n = Number.parseInt(valor, 10);
  return Number.isFinite(n) && n > 0 ? n : padrao;
}

function linhaParaResumo(linha) {
  return {
    id: linha.ID,
    nomePopular: linha.NOME_POPULAR,
    nomeCientifico: linha.NOME_CIENTIFICO,
    perfilClimatico: linha.PERFIL_CLIMATICO,
    estacaoPreferida: linha.ESTACAO_PREFERIDA,
    umidadeSoloMin: linha.UMIDADE_SOLO_MIN,
    umidadeSoloMax: linha.UMIDADE_SOLO_MAX,
    fonte: linha.FONTE,
  };
}

async function buscar({ busca, pagina, limite }) {
  const termo = String(busca || '').trim();
  const padrao = termo ? `%${escaparLike(normalizarTexto(termo))}%` : null;
  const paginaFinal = paginaValida(pagina, 1);
  const limiteFinal = Math.min(Math.max(paginaValida(limite, 20), 1), 50);
  const offset = (paginaFinal - 1) * limiteFinal;

  const filtro = `(:padrao IS NULL
      OR ${EXPRESSAO_NORMALIZADA('nome_popular')} LIKE :padrao ESCAPE '\\'
      OR ${EXPRESSAO_NORMALIZADA('nome_cientifico')} LIKE :padrao ESCAPE '\\')`;

  const total = await ORACLE_DB.executar(
    `SELECT COUNT(*) AS TOTAL FROM planta WHERE ${filtro}`,
    { padrao },
  );

  const resultado = await ORACLE_DB.executar(
    `SELECT id, nome_popular, nome_cientifico, perfil_climatico,
            estacao_preferida, umidade_solo_min, umidade_solo_max, fonte
       FROM planta
      WHERE ${filtro}
      ORDER BY nome_popular
      OFFSET :offset ROWS FETCH NEXT :limite ROWS ONLY`,
    { padrao, offset, limite: limiteFinal },
  );

  return {
    plantas: (resultado.rows || []).map(linhaParaResumo),
    total: total.rows[0].TOTAL,
    pagina: paginaFinal,
    limite: limiteFinal,
  };
}

async function obter(id, conexao) {
  const executar = conexao
    ? (sql, binds) => conexao.execute(sql, binds)
    : (sql, binds) => ORACLE_DB.executar(sql, binds);

  const resultado = await executar(
    `SELECT id, nome_popular, nome_cientifico, descricao, perfil_climatico,
            estacao_preferida, umidade_solo_min, umidade_solo_max,
            dias_germinacao, dias_floracao, dias_amadurecimento, fonte,
            criado_em, atualizado_em
       FROM planta
      WHERE id = :id`,
    { id },
  );

  const linha = (resultado.rows || [])[0];
  if (!linha) return null;

  const regioes = await executar(
    'SELECT regiao FROM planta_regiao WHERE planta_id = :id ORDER BY regiao',
    { id },
  );
  const cuidados = await executar(
    'SELECT tipo, descricao FROM planta_cuidado WHERE planta_id = :id ORDER BY id',
    { id },
  );
  const imagem = await executar(
    'SELECT planta_id FROM planta_imagem WHERE planta_id = :id',
    { id },
  );

  return {
    id: linha.ID,
    nomePopular: linha.NOME_POPULAR,
    nomeCientifico: linha.NOME_CIENTIFICO,
    descricao: linha.DESCRICAO,
    perfilClimatico: linha.PERFIL_CLIMATICO,
    estacaoPreferida: linha.ESTACAO_PREFERIDA,
    umidadeSoloMin: linha.UMIDADE_SOLO_MIN,
    umidadeSoloMax: linha.UMIDADE_SOLO_MAX,
    diasGerminacao: linha.DIAS_GERMINACAO,
    diasFloracao: linha.DIAS_FLORACAO,
    diasAmadurecimento: linha.DIAS_AMADURECIMENTO,
    fonte: linha.FONTE,
    regioes: (regioes.rows || []).map((r) => r.REGIAO),
    cuidados: (cuidados.rows || []).map((c) => ({
      tipo: c.TIPO,
      descricao: c.DESCRICAO,
    })),
    temImagem: (imagem.rows || []).length > 0,
  };
}

async function inserirFilhos(conexao, plantaId, dados) {
  for (const regiao of dados.regioes || []) {
    await conexao.execute(
      'INSERT INTO planta_regiao (planta_id, regiao) VALUES (:plantaId, :regiao)',
      { plantaId, regiao },
    );
  }
  for (const cuidado of dados.cuidados || []) {
    await conexao.execute(
      `INSERT INTO planta_cuidado (planta_id, tipo, descricao)
       VALUES (:plantaId, :tipo, :descricao)`,
      { plantaId, tipo: cuidado.tipo, descricao: cuidado.descricao },
    );
  }
}

function bindsPlanta(dados) {
  return {
    nomePopular: dados.nomePopular,
    nomeCientifico: dados.nomeCientifico,
    descricao: dados.descricao ?? null,
    perfilClimatico: dados.perfilClimatico ?? null,
    estacaoPreferida: dados.estacaoPreferida ?? null,
    umidadeSoloMin: dados.umidadeSoloMin ?? null,
    umidadeSoloMax: dados.umidadeSoloMax ?? null,
    diasGerminacao: dados.diasGerminacao ?? null,
    diasFloracao: dados.diasFloracao ?? null,
    diasAmadurecimento: dados.diasAmadurecimento ?? null,
    fonte: dados.fonte ?? null,
  };
}

async function criar(dados) {
  return ORACLE_DB.comConexao(async (conexao) => {
    await conexao.execute(
      `INSERT INTO planta (nome_popular, nome_cientifico, descricao, perfil_climatico,
                           estacao_preferida, umidade_solo_min, umidade_solo_max,
                           dias_germinacao, dias_floracao, dias_amadurecimento, fonte)
       VALUES (:nomePopular, :nomeCientifico, :descricao, :perfilClimatico,
               :estacaoPreferida, :umidadeSoloMin, :umidadeSoloMax,
               :diasGerminacao, :diasFloracao, :diasAmadurecimento, :fonte)`,
      bindsPlanta(dados),
    );

    const criado = await conexao.execute(
      'SELECT id FROM planta WHERE nome_cientifico = :nomeCientifico',
      { nomeCientifico: dados.nomeCientifico },
    );
    const id = criado.rows[0].ID;
    await inserirFilhos(conexao, id, dados);
    await conexao.commit();

    return obter(id, conexao);
  });
}

async function atualizar(id, dados) {
  return ORACLE_DB.comConexao(async (conexao) => {
    const existe = await conexao.execute('SELECT id FROM planta WHERE id = :id', { id });
    if ((existe.rows || []).length === 0) return null;

    await conexao.execute(
      `UPDATE planta
          SET nome_popular = :nomePopular,
              nome_cientifico = :nomeCientifico,
              descricao = :descricao,
              perfil_climatico = :perfilClimatico,
              estacao_preferida = :estacaoPreferida,
              umidade_solo_min = :umidadeSoloMin,
              umidade_solo_max = :umidadeSoloMax,
              dias_germinacao = :diasGerminacao,
              dias_floracao = :diasFloracao,
              dias_amadurecimento = :diasAmadurecimento,
              fonte = :fonte,
              atualizado_em = SYS_EXTRACT_UTC(SYSTIMESTAMP)
        WHERE id = :id`,
      { ...bindsPlanta(dados), id },
    );

    await conexao.execute('DELETE FROM planta_regiao WHERE planta_id = :id', { id });
    await conexao.execute('DELETE FROM planta_cuidado WHERE planta_id = :id', { id });
    await inserirFilhos(conexao, id, dados);
    await conexao.commit();

    return obter(id, conexao);
  });
}

async function remover(id) {
  const resultado = await ORACLE_DB.executar(
    'DELETE FROM planta WHERE id = :id',
    { id },
    { autoCommit: true },
  );
  return resultado.rowsAffected > 0;
}

async function obterImagem(id) {
  const resultado = await ORACLE_DB.executar(
    'SELECT mime, imagem FROM planta_imagem WHERE planta_id = :id',
    { id },
  );
  const linha = (resultado.rows || [])[0];
  if (!linha) return null;
  return { mime: linha.MIME, imagem: linha.IMAGEM };
}

async function salvarImagem(id, mime, imagem) {
  const existe = await ORACLE_DB.comConexao(async (conexao) => {
    const planta = await conexao.execute('SELECT id FROM planta WHERE id = :id', { id });
    if ((planta.rows || []).length === 0) return false;

    await conexao.execute(
      `MERGE INTO planta_imagem destino
       USING (SELECT :id AS planta_id FROM dual) origem
          ON (destino.planta_id = origem.planta_id)
        WHEN MATCHED THEN
          UPDATE SET mime = :mime, imagem = :imagem,
                     atualizada_em = SYS_EXTRACT_UTC(SYSTIMESTAMP)
        WHEN NOT MATCHED THEN
          INSERT (planta_id, mime, imagem) VALUES (:id, :mime, :imagem)`,
      { id, mime, imagem },
    );
    await conexao.commit();
    return true;
  });
  return existe;
}

async function removerImagem(id) {
  const resultado = await ORACLE_DB.executar(
    'DELETE FROM planta_imagem WHERE planta_id = :id',
    { id },
    { autoCommit: true },
  );
  return resultado.rowsAffected > 0;
}

module.exports = {
  normalizarTexto,
  buscar,
  obter,
  criar,
  atualizar,
  remover,
  obterImagem,
  salvarImagem,
  removerImagem,
};
