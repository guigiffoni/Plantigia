'use strict';

/**
 * Seed curado do catálogo (fase 4).
 * Idempotente: ignora plantas cujo nome científico já existe.
 * Uso: npm run db:seed
 *
 * Para importar do Perenual futuramente, gere o mesmo formato a partir da API
 * e mantenha a fonte em 'Perenual'. A API em runtime não depende de provedores.
 */

const db = require('../src/db');

const PLANTAS = [
  {
    nomePopular: 'Manjericão',
    nomeCientifico: 'Ocimum basilicum',
    descricao: 'Erva aromática anual, fácil de cultivar em vasos e canteiros. Folhas usadas em culinária e chás.',
    perfilClimatico: 'Tropical e subtropical, sensível a frio',
    estacaoPreferida: 'Primavera e verão',
    umidadeSoloMin: 40,
    umidadeSoloMax: 60,
    diasGerminacao: 7,
    diasFloracao: 60,
    diasAmadurecimento: 45,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Nordeste', 'Centro-Oeste'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Sol pleno, ao menos 6 horas por dia.' },
      { tipo: 'Rega', descricao: 'Manter o solo úmido, sem encharcar; regar 2 a 3 vezes por semana.' },
      { tipo: 'Poda', descricao: 'Colher as pontas com frequência para estimular ramificação.' },
    ],
  },
  {
    nomePopular: 'Alface',
    nomeCientifico: 'Lactuca sativa',
    descricao: 'Hortaliça folhosa de ciclo curto, ideal para hortas domésticas e cultivo em vasos.',
    perfilClimatico: 'Temperado ameno; tolera calor com sombreamento',
    estacaoPreferida: 'Outono e inverno',
    umidadeSoloMin: 60,
    umidadeSoloMax: 80,
    diasGerminacao: 7,
    diasFloracao: null,
    diasAmadurecimento: 60,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Sul', 'Nordeste'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Sol parcial; evitar sol forte do meio-dia em regiões quentes.' },
      { tipo: 'Rega', descricao: 'Solo sempre úmido, regas leves e frequentes.' },
      { tipo: 'Solo', descricao: 'Solo fértil e bem drenado, rico em matéria orgânica.' },
    ],
  },
  {
    nomePopular: 'Tomate',
    nomeCientifico: 'Solanum lycopersicum',
    descricao: 'Fruto muito cultivado em hortas, exige tutoramento e boa exposição solar.',
    perfilClimatico: 'Tropical e subtropical, entre 20 e 30 °C',
    estacaoPreferida: 'Primavera e verão',
    umidadeSoloMin: 50,
    umidadeSoloMax: 70,
    diasGerminacao: 10,
    diasFloracao: 60,
    diasAmadurecimento: 90,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Sul', 'Centro-Oeste', 'Nordeste'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Sol pleno, mínimo de 6 a 8 horas diárias.' },
      { tipo: 'Tutoramento', descricao: 'Usar estacas ou fitas para sustentar a planta e evitar tombamento.' },
      { tipo: 'Rega', descricao: 'Rega regular na base; evitar molhar as folhas para prevenir fungos.' },
    ],
  },
  {
    nomePopular: 'Pimentão',
    nomeCientifico: 'Capsicum annuum',
    descricao: 'Hortaliça fruto de clima quente, boa para vasos grandes e canteiros.',
    perfilClimatico: 'Tropical e subtropical',
    estacaoPreferida: 'Primavera e verão',
    umidadeSoloMin: 50,
    umidadeSoloMax: 70,
    diasGerminacao: 14,
    diasFloracao: 70,
    diasAmadurecimento: 100,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Centro-Oeste', 'Nordeste'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Sol pleno com boa luminosidade.' },
      { tipo: 'Rega', descricao: 'Solo úmido, sem excesso; evitar encharcamento.' },
    ],
  },
  {
    nomePopular: 'Hortelã',
    nomeCientifico: 'Mentha spicata',
    descricao: 'Erva perene vigorosa, se espalha com facilidade; prefira cultivar em vaso.',
    perfilClimatico: 'Temperado e subtropical',
    estacaoPreferida: 'Primavera e verão',
    umidadeSoloMin: 50,
    umidadeSoloMax: 70,
    diasGerminacao: 10,
    diasFloracao: 60,
    diasAmadurecimento: null,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Sul', 'Nordeste'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Meia-sombra ou sol da manhã.' },
      { tipo: 'Rega', descricao: 'Regas frequentes; gosta de solo levemente úmido.' },
      { tipo: 'Contenção', descricao: 'Cultivar em vaso para controlar o crescimento por estolões.' },
    ],
  },
  {
    nomePopular: 'Alecrim',
    nomeCientifico: 'Salvia rosmarinus',
    descricao: 'Erva perene mediterrânea, resistente à seca e muito usada na culinária.',
    perfilClimatico: 'Mediterrâneo, quente e seco',
    estacaoPreferida: 'Ano todo',
    umidadeSoloMin: 30,
    umidadeSoloMax: 50,
    diasGerminacao: 15,
    diasFloracao: 90,
    diasAmadurecimento: null,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Sul', 'Centro-Oeste'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Sol pleno.' },
      { tipo: 'Rega', descricao: 'Pouca água; deixar o solo secar entre as regas.' },
      { tipo: 'Solo', descricao: 'Solo arenoso e bem drenado.' },
    ],
  },
  {
    nomePopular: 'Salsinha',
    nomeCientifico: 'Petroselinum crispum',
    descricao: 'Erva bienal de folhas verdes, comum em temperos e guarnições.',
    perfilClimatico: 'Temperado ameno',
    estacaoPreferida: 'Outono e inverno',
    umidadeSoloMin: 50,
    umidadeSoloMax: 70,
    diasGerminacao: 14,
    diasFloracao: 70,
    diasAmadurecimento: 75,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Sul'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Sol parcial ou sol da manhã.' },
      { tipo: 'Rega', descricao: 'Manter solo úmido sem encharcar.' },
    ],
  },
  {
    nomePopular: 'Cebolinha',
    nomeCientifico: 'Allium fistulosum',
    descricao: 'Erva perene de folhas tubulares, fácil de manter em vasos.',
    perfilClimatico: 'Temperado a subtropical',
    estacaoPreferida: 'Outono e primavera',
    umidadeSoloMin: 50,
    umidadeSoloMax: 70,
    diasGerminacao: 10,
    diasFloracao: 60,
    diasAmadurecimento: null,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Sul', 'Nordeste'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Sol pleno ou meia-sombra.' },
      { tipo: 'Rega', descricao: 'Regar quando a superfície do solo começar a secar.' },
    ],
  },
  {
    nomePopular: 'Morango',
    nomeCientifico: 'Fragaria x ananassa',
    descricao: 'Fruto rasteiro de clima ameno, cultivo comum em vasos suspensos.',
    perfilClimatico: 'Temperado, entre 15 e 25 °C',
    estacaoPreferida: 'Inverno e primavera',
    umidadeSoloMin: 60,
    umidadeSoloMax: 80,
    diasGerminacao: 20,
    diasFloracao: 90,
    diasAmadurecimento: 120,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Sul'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Sol pleno com alguma proteção no calor intenso.' },
      { tipo: 'Rega', descricao: 'Regas regulares sem molhar os frutos.' },
    ],
  },
  {
    nomePopular: 'Girassol',
    nomeCientifico: 'Helianthus annuus',
    descricao: 'Flor anual de grande porte, atrai polinizadores e precisa de muito sol.',
    perfilClimatico: 'Tropical e subtropical',
    estacaoPreferida: 'Primavera e verão',
    umidadeSoloMin: 40,
    umidadeSoloMax: 60,
    diasGerminacao: 7,
    diasFloracao: 70,
    diasAmadurecimento: 90,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Centro-Oeste', 'Nordeste', 'Sul'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Sol pleno, no mínimo 6 horas diárias.' },
      { tipo: 'Rega', descricao: 'Regas profundas e regulares durante o crescimento.' },
    ],
  },
  {
    nomePopular: 'Suculenta (Echeveria)',
    nomeCientifico: 'Echeveria elegans',
    descricao: 'Suculenta em roseta, resistente e de baixa manutenção.',
    perfilClimatico: 'Quente e seco',
    estacaoPreferida: 'Ano todo',
    umidadeSoloMin: 20,
    umidadeSoloMax: 40,
    diasGerminacao: 20,
    diasFloracao: null,
    diasAmadurecimento: null,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Centro-Oeste', 'Nordeste'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Muito sol, com proteção nos dias mais quentes.' },
      { tipo: 'Rega', descricao: 'Regar apenas quando o substrato estiver seco.' },
    ],
  },
  {
    nomePopular: 'Samambaia',
    nomeCientifico: 'Nephrolepis exaltata',
    descricao: 'Planta ornamental de folhagem densa, ideal para ambientes sombreados.',
    perfilClimatico: 'Tropical úmido',
    estacaoPreferida: 'Ano todo',
    umidadeSoloMin: 60,
    umidadeSoloMax: 80,
    diasGerminacao: null,
    diasFloracao: null,
    diasAmadurecimento: null,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Sul', 'Nordeste'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Luz difusa; evitar sol direto.' },
      { tipo: 'Rega', descricao: 'Manter o substrato úmido e borrifar água nas folhas.' },
    ],
  },
  {
    nomePopular: 'Espada-de-são-jorge',
    nomeCientifico: 'Dracaena trifasciata',
    descricao: 'Planta resistente de folhas eretas, tolera pouca luz e rega espaçada.',
    perfilClimatico: 'Tropical seco',
    estacaoPreferida: 'Ano todo',
    umidadeSoloMin: 20,
    umidadeSoloMax: 40,
    diasGerminacao: null,
    diasFloracao: null,
    diasAmadurecimento: null,
    fonte: 'Curadoria Plantigia',
    regioes: ['Sudeste', 'Centro-Oeste', 'Nordeste', 'Sul'],
    cuidados: [
      { tipo: 'Luz', descricao: 'De meia-sombra a sol pleno.' },
      { tipo: 'Rega', descricao: 'Regar pouco; deixar secar bem entre as regas.' },
    ],
  },
  {
    nomePopular: 'Coentro',
    nomeCientifico: 'Coriandrum sativum',
    descricao: 'Erva anual de crescimento rápido, muito usada na culinária nordestina.',
    perfilClimatico: 'Tropical e subtropical',
    estacaoPreferida: 'Outono e inverno',
    umidadeSoloMin: 50,
    umidadeSoloMax: 70,
    diasGerminacao: 10,
    diasFloracao: 45,
    diasAmadurecimento: 50,
    fonte: 'Curadoria Plantigia',
    regioes: ['Nordeste', 'Sudeste', 'Centro-Oeste'],
    cuidados: [
      { tipo: 'Luz', descricao: 'Sol pleno ou sol da manhã.' },
      { tipo: 'Rega', descricao: 'Regas leves e frequentes.' },
    ],
  },
];

async function main() {
  await db.inicializar();
  const banco = db.status();
  if (!banco.disponivel) throw new Error(`Oracle indisponível: ${banco.erro}`);

  let inseridas = 0;
  let ignoradas = 0;

  for (const planta of PLANTAS) {
    await db.comConexao(async (conexao) => {
      const existe = await conexao.execute(
        'SELECT id FROM planta WHERE nome_cientifico = :nome',
        { nome: planta.nomeCientifico },
      );
      if ((existe.rows || []).length > 0) {
        ignoradas += 1;
        return;
      }

      await conexao.execute(
        `INSERT INTO planta (nome_popular, nome_cientifico, descricao, perfil_climatico,
                             estacao_preferida, umidade_solo_min, umidade_solo_max,
                             dias_germinacao, dias_floracao, dias_amadurecimento, fonte)
         VALUES (:nomePopular, :nomeCientifico, :descricao, :perfilClimatico,
                 :estacaoPreferida, :umidadeSoloMin, :umidadeSoloMax,
                 :diasGerminacao, :diasFloracao, :diasAmadurecimento, :fonte)`,
        {
          nomePopular: planta.nomePopular,
          nomeCientifico: planta.nomeCientifico,
          descricao: planta.descricao,
          perfilClimatico: planta.perfilClimatico,
          estacaoPreferida: planta.estacaoPreferida,
          umidadeSoloMin: planta.umidadeSoloMin,
          umidadeSoloMax: planta.umidadeSoloMax,
          diasGerminacao: planta.diasGerminacao,
          diasFloracao: planta.diasFloracao,
          diasAmadurecimento: planta.diasAmadurecimento,
          fonte: planta.fonte,
        },
      );

      const criado = await conexao.execute(
        'SELECT id FROM planta WHERE nome_cientifico = :nome',
        { nome: planta.nomeCientifico },
      );
      const plantaId = criado.rows[0].ID;

      for (const regiao of planta.regioes) {
        await conexao.execute(
          'INSERT INTO planta_regiao (planta_id, regiao) VALUES (:plantaId, :regiao)',
          { plantaId, regiao },
        );
      }
      for (const cuidado of planta.cuidados) {
        await conexao.execute(
          `INSERT INTO planta_cuidado (planta_id, tipo, descricao)
           VALUES (:plantaId, :tipo, :descricao)`,
          { plantaId, tipo: cuidado.tipo, descricao: cuidado.descricao },
        );
      }

      await conexao.commit();
      inseridas += 1;
    });
  }

  console.log(`[seed] ${inseridas} plantas inseridas, ${ignoradas} já existentes.`);
}

main()
  .then(async () => {
    await db.fechar();
    process.exit(0);
  })
  .catch(async (erro) => {
    console.error(`[seed] falhou: ${erro.message}`);
    await db.fechar();
    process.exit(1);
  });
