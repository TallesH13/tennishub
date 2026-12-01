import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { ConfigError, loadConfig, loadEnvFile, type AppConfig } from './config/env.js';
import { checkDatabase, describeCheck, resetDatabase } from './db/maintenance.js';
import { migrate } from './db/migrate.js';
import { createPool } from './db/pool.js';
import { ownerFromEnv, seed } from './db/seed.js';
import { todayInSaoPaulo } from './modules/schedule/schedule.service.js';
import { hasWebBuild } from './modules/web/web-app.routes.js';
import { startServer } from './start.js';

/**
 * Sobe o protótipo para a apresentação com um comando (#33):
 * banco → migrations → dados de exemplo → build do Flutter → API servindo o app.
 *
 * Opções: --reset (zera os dados antes), --skip-build (usa o build que já existe).
 */

/** Meta de tempo de resposta da grade de horários (RNF03). */
export const GRID_RESPONSE_LIMIT_MS = 1500;

const APP_DIR = fileURLToPath(new URL('../../app', import.meta.url));

function step(number: number, text: string): void {
  console.log(`\n[${number}/6] ${text}`);
}

function fail(message: string): never {
  console.error(`\nERRO: ${message}`);
  process.exit(1);
}

function buildFlutterWeb(config: AppConfig): void {
  // No Windows o Flutter é um .bat, que só roda pelo shell.
  const result = spawnSync(
    'flutter',
    ['build', 'web', '--release', '--dart-define=API_MODE=http'],
    { cwd: APP_DIR, stdio: 'inherit', shell: process.platform === 'win32' },
  );
  if (result.status === 0) return;

  const notInstalled = result.error !== undefined || result.status === 127;
  if (notInstalled && hasWebBuild(config.webAppDir)) {
    console.warn('Flutter não encontrado: usando o build que já existe em app/build/web.');
    return;
  }
  fail(
    notInstalled
      ? 'Flutter não encontrado no PATH e não há build em app/build/web. Instale o Flutter ou gere o build em outra máquina e copie a pasta app/build/web.'
      : 'O "flutter build web" falhou. Veja o erro acima.',
  );
}

/** Pede a grade duas vezes: a primeira aquece a conexão; a segunda é a que vale. */
async function measureGrid(url: string): Promise<number> {
  const endpoint = `${url}/api/availability?date=${todayInSaoPaulo()}`;
  let elapsed = 0;
  for (let attempt = 0; attempt < 2; attempt++) {
    const started = performance.now();
    const response = await fetch(endpoint);
    await response.arrayBuffer();
    elapsed = Math.round(performance.now() - started);
    if (!response.ok) throw new Error(`A grade respondeu ${response.status}.`);
  }
  return elapsed;
}

async function main(): Promise<void> {
  const reset = process.argv.includes('--reset');
  const skipBuild = process.argv.includes('--skip-build');

  loadEnvFile();
  const config = loadConfig();
  const owner = ownerFromEnv();

  step(1, 'Conferindo o banco (no Neon, a primeira consulta acorda o banco e pode demorar)');
  const pool = createPool(config.databaseUrlDirect);
  try {
    try {
      const check = await checkDatabase(pool, config.databaseUrlDirect);
      console.log(describeCheck(check));
    } catch (error) {
      fail(
        `Sem conexão com o banco (${error instanceof Error ? error.message : String(error)}).\n` +
          'Confira a internet e as URLs do Neon no .env. Plano B: PostgreSQL local, trocando a DATABASE_URL (veja o README).',
      );
    }

    step(2, 'Aplicando as migrations');
    const applied = await migrate({ databaseUrl: config.databaseUrlDirect });
    console.log(applied.length ? `Aplicadas: ${applied.join(', ')}` : 'Banco já atualizado.');

    step(
      3,
      reset ? 'Zerando os dados e carregando os de exemplo' : 'Carregando os dados de exemplo',
    );
    if (reset) await resetDatabase(pool);
    const seeded = await seed(pool, owner);
    console.log(
      seeded.courtsCreated > 0
        ? `${seeded.courtsCreated} quadras e ${seeded.bookingsCreated} reservas de exemplo criadas.`
        : 'Dados já existentes mantidos (use --reset para recomeçar do zero).',
    );
  } finally {
    await pool.end();
  }

  step(
    4,
    skipBuild
      ? 'Build do app: usando o que já existe'
      : 'Gerando o build do app (flutter build web)',
  );
  if (!skipBuild) buildFlutterWeb(config);
  if (!hasWebBuild(config.webAppDir)) {
    fail(`Não há build em ${config.webAppDir}. Rode sem --skip-build.`);
  }

  step(5, 'Subindo a API e o app');
  const server = await startServer({ ...config, logLevel: 'warn' });

  step(6, 'Conferindo o tempo de resposta da grade de horários');
  const gridMs = await measureGrid(server.url);
  console.log(
    gridMs <= GRID_RESPONSE_LIMIT_MS
      ? `Grade em ${gridMs} ms (meta: até ${GRID_RESPONSE_LIMIT_MS} ms).`
      : `ATENÇÃO: grade em ${gridMs} ms, acima da meta de ${GRID_RESPONSE_LIMIT_MS} ms. Confira a internet ou use o plano B.`,
  );

  console.log(`\nPronto! Abra ${server.url} no Chrome.`);
  console.log(
    `Painel do proprietário: ${server.url}/#/login (login: OWNER_EMAIL e OWNER_PASSWORD do .env)`,
  );
  console.log('Para encerrar, aperte Ctrl+C.');
}

try {
  await main();
} catch (error: unknown) {
  fail(
    error instanceof ConfigError
      ? error.message
      : error instanceof Error
        ? error.message
        : String(error),
  );
}
