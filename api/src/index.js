'use strict';

const express = require('express');
const cors = require('cors');

const config = require('./config');
const db = require('./db');
const healthRoutes = require('./routes/health');
const authRoutes = require('./routes/auth');
const plantasRoutes = require('./routes/plantas');
const identificacaoRoutes = require('./routes/identificacao');
const climaRoutes = require('./routes/clima');
const minhasPlantasRoutes = require('./routes/minhas-plantas');
const dispositivosRoutes = require('./routes/dispositivos');
const leiturasRoutes = require('./routes/leituras');
const mqtt = require('./services/mqtt');
const { responderErro } = require('./http');

const app = express();

app.disable('x-powered-by');
app.use(cors());
app.use(express.json({ limit: '2mb' }));

app.use('/api/v1', healthRoutes);
app.use('/api/v1', authRoutes);
app.use('/api/v1', plantasRoutes);
app.use('/api/v1', identificacaoRoutes);
app.use('/api/v1', climaRoutes);
app.use('/api/v1', minhasPlantasRoutes);
app.use('/api/v1', dispositivosRoutes);
app.use('/api/v1', leiturasRoutes);

app.use((req, res) => {
  return responderErro(res, 404, 'NAO_ENCONTRADO', 'Rota não encontrada.');
});

app.use((erro, req, res, next) => {
  if (erro instanceof SyntaxError && erro.status === 400 && 'body' in erro) {
    return responderErro(res, 400, 'JSON_INVALIDO', 'Corpo JSON inválido.');
  }
  console.error('[api] erro não tratado:', erro);
  return responderErro(res, 500, 'ERRO_INTERNO', 'Erro interno inesperado.');
});

async function iniciar() {
  const servidor = app.listen(config.port, '0.0.0.0', () => {
    console.log(`[api] Plantigia API em http://localhost:${config.port}/api/v1`);
    console.log(`[api] health: http://localhost:${config.port}/api/v1/health`);
  });

  // O health responde imediatamente; a conexão com o Oracle evolui em segundo plano.
  db.inicializar()
    .then(() => {
      const banco = db.status();
      if (!banco.disponivel) {
        console.warn(`[api] iniciando sem banco: ${banco.erro || 'motivo desconhecido'}`);
      }
    })
    .catch((erro) => {
      console.warn(`[db] falha na inicialização: ${erro.message}`);
    });

  mqtt.iniciar();

  const encerrar = async (sinal) => {
    console.log(`[api] recebido ${sinal}; encerrando...`);
    mqtt.encerrar();
    servidor.close(async () => {
      await db.fechar();
      process.exit(0);
    });
    setTimeout(() => process.exit(1), 10000).unref();
  };

  process.on('SIGINT', () => encerrar('SIGINT'));
  process.on('SIGTERM', () => encerrar('SIGTERM'));
}

if (require.main === module) {
  iniciar().catch((erro) => {
    console.error('[api] falha ao iniciar:', erro);
    process.exit(1);
  });
}

module.exports = { app, iniciar };
