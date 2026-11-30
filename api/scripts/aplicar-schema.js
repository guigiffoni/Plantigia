'use strict';

/**
 * Aplica sql/schema.sql no schema configurado no .env (DB_USER).
 * Uso: npm run db:schema
 *
 * O schema precisa existir e o usuário precisa de quota em DATA.
 * Statements já existentes (ORA-00955 / ORA-01408) são ignorados.
 */

const fs = require('fs');
const path = require('path');

const db = require('../src/db');
const config = require('../src/config');

function dividirStatements(sql) {
  const semComentarios = sql
    .split('\n')
    .filter((linha) => !linha.trim().startsWith('--'))
    .join('\n');

  return semComentarios
    .split(/;\s*(?:\r?\n|$)/)
    .map((s) => s.trim())
    .filter(Boolean);
}

async function main() {
  const arquivo = path.join(__dirname, '..', 'sql', 'schema.sql');
  const sql = fs.readFileSync(arquivo, 'utf8');
  const statements = dividirStatements(sql);

  await db.inicializar();
  const banco = db.status();
  if (!banco.disponivel) {
    throw new Error(`Oracle indisponível: ${banco.erro}`);
  }

  console.log(`[schema] aplicando ${statements.length} statements como ${config.db.user}`);
  let aplicados = 0;

  for (const statement of statements) {
    const resumo = statement.replace(/\s+/g, ' ').slice(0, 70);
    try {
      await db.executar(statement, {}, { autoCommit: true });
      aplicados += 1;
      console.log(`  ok   ${resumo}`);
    } catch (erro) {
      // 955 = nome já existe; 1408 = índice já existe; 2260 = coluna já existe.
      if (['ORA-00955', 'ORA-01408', 'ORA-02260'].includes(erro.code)) {
        console.log(`  skip ${resumo} (${erro.code})`);
      } else {
        console.error(`  ERRO ${resumo}`);
        throw erro;
      }
    }
  }

  console.log(`[schema] concluído: ${aplicados} aplicados, ${statements.length - aplicados} ignorados.`);
}

main()
  .then(async () => {
    await db.fechar();
    process.exit(0);
  })
  .catch(async (erro) => {
    console.error(`[schema] falhou: ${erro.message}`);
    await db.fechar();
    process.exit(1);
  });
