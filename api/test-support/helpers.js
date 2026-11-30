'use strict';

const { app } = require('../src/index');

/**
 * Sobe o app em porta efêmera e passa a base URL para o teste.
 * Fecha o servidor ao final, mesmo em caso de falha.
 */
function comServidor(fn) {
  return async () => {
    const servidor = app.listen(0, '127.0.0.1');
    await new Promise((resolve) => servidor.once('listening', resolve));
    const { port } = servidor.address();
    try {
      await fn(`http://127.0.0.1:${port}`);
    } finally {
      await new Promise((resolve) => servidor.close(resolve));
    }
  };
}

module.exports = { comServidor };
