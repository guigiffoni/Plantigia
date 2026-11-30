'use strict';

/**
 * Simulador de leituras do ESP32 via HTTP (fase 7).
 *
 * Uso:
 *   SIM_USER=ana.silva SIM_SENHA=segredo123 SIM_PLANTA_ID=1 \
 *   SIM_QUANTIDADE=12 node scripts/simular-leituras.js
 *
 * Variáveis:
 *   API_URL           (padrão http://localhost:3001/api/v1)
 *   SIM_USER          username existente (obrigatório)
 *   SIM_SENHA         senha do usuário (obrigatório)
 *   SIM_DISPOSITIVO   identificador do dispositivo (padrão ESP32-DEMO-01)
 *   SIM_PLANTA_ID     planta associada às leituras (opcional)
 *   SIM_QUANTIDADE    número de leituras (padrão 10)
 *   SIM_INTERVALO_MS  pausa entre leituras (padrão 0)
 */

const base = (process.env.API_URL || 'http://localhost:3001/api/v1').replace(/\/$/, '');
const usuario = process.env.SIM_USER || '';
const senha = process.env.SIM_SENHA || '';
const identificador = process.env.SIM_DISPOSITIVO || 'ESP32-DEMO-01';
const plantaId = process.env.SIM_PLANTA_ID ? Number(process.env.SIM_PLANTA_ID) : null;
const quantidade = Math.max(1, Number(process.env.SIM_QUANTIDADE || 10));
const intervalo = Math.max(0, Number(process.env.SIM_INTERVALO_MS || 0));

function esperar(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function json(rota, opcoes = {}) {
  const resposta = await fetch(`${base}${rota}`, opcoes);
  const texto = await resposta.text();
  let corpo = null;
  try {
    corpo = texto ? JSON.parse(texto) : null;
  } catch (_) {
    corpo = texto;
  }
  return { status: resposta.status, corpo };
}

async function main() {
  if (!usuario || !senha) {
    throw new Error('Defina SIM_USER e SIM_SENHA.');
  }

  const login = await json('/auth/login', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ username: usuario, senha }),
  });
  if (login.status !== 200) {
    throw new Error(`login falhou (${login.status}): ${JSON.stringify(login.corpo)}`);
  }
  const token = login.corpo.token;
  const auth = { authorization: `Bearer ${token}` };

  const existentes = await json('/dispositivos', { headers: auth });
  const lista = (existentes.corpo && existentes.corpo.dispositivos) || [];
  let dispositivo = lista.find((d) => d.identificador === identificador);

  if (!dispositivo) {
    const criado = await json('/dispositivos', {
      method: 'POST',
      headers: { ...auth, 'content-type': 'application/json' },
      body: JSON.stringify({ identificador, nome: 'ESP32 (simulado)' }),
    });
    if (criado.status !== 201) {
      throw new Error(`cadastro do dispositivo falhou (${criado.status}): ${JSON.stringify(criado.corpo)}`);
    }
    dispositivo = criado.corpo;
    console.log(`[sim] dispositivo criado: ${identificador} (id ${dispositivo.id})`);
  } else {
    console.log(`[sim] usando dispositivo: ${identificador} (id ${dispositivo.id})`);
  }

  for (let i = 0; i < quantidade; i += 1) {
    const medidoEm = new Date(Date.now() - (quantidade - i) * 60 * 60 * 1000);
    const umidadeSolo = 30 + ((i * 7) % 40);
    const leitura = await json(`/dispositivos/${dispositivo.id}/leituras`, {
      method: 'POST',
      headers: { ...auth, 'content-type': 'application/json' },
      body: JSON.stringify({
        temperatura: 22 + (i % 6),
        umidadeAr: 55 + (i % 20),
        umidadeSolo,
        medidoEm: medidoEm.toISOString(),
        ...(plantaId ? { plantaId } : {}),
      }),
    });
    const status = leitura.status === 201 ? 'ok' : `ERRO ${leitura.status}`;
    console.log(
      `[sim] ${status} ${medidoEm.toISOString()} solo=${umidadeSolo}%`,
    );
    if (intervalo > 0) await esperar(intervalo);
  }
}

main()
  .then(() => process.exit(0))
  .catch((erro) => {
    console.error(`[sim] ${erro.message}`);
    process.exit(1);
  });
