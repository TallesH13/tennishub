import type { FastifyInstance } from 'fastify';
import type pg from 'pg';
import { buildApp } from './app.js';
import type { AppConfig } from './config/env.js';
import { createPool } from './db/pool.js';
import { hasWebBuild } from './modules/web/web-app.routes.js';

export type RunningServer = {
  app: FastifyInstance;
  pool: pg.Pool;
  /** Endereço para abrir no navegador. */
  url: string;
  /** Se o build do Flutter está sendo servido na raiz. */
  servesWebApp: boolean;
  close: () => Promise<void>;
};

/** Sobe a API (e o build do Flutter, se existir) e fecha tudo no Ctrl+C. */
export async function startServer(config: AppConfig): Promise<RunningServer> {
  const pool = createPool(config.databaseUrl);
  const servesWebApp = hasWebBuild(config.webAppDir);

  const app = await buildApp(
    {
      db: pool,
      bookingWindowDays: config.bookingWindowDays,
      cancellationDeadlineHours: config.cancellationDeadlineHours,
      webDir: servesWebApp ? config.webAppDir : null,
    },
    {
      logger: {
        level: config.logLevel,
        // Nunca registrar senha, cookie de sessão ou cabeçalho de autorização.
        redact: ['req.headers.authorization', 'req.headers.cookie', 'body.password'],
      },
    },
  );

  const close = async () => {
    await app.close();
    await pool.end();
  };
  const shutdown = async (signal: string) => {
    app.log.info({ signal }, 'encerrando');
    await close();
    process.exit(0);
  };
  process.on('SIGINT', () => void shutdown('SIGINT'));
  process.on('SIGTERM', () => void shutdown('SIGTERM'));

  await app.listen({ host: config.host, port: config.port });

  const host = config.host === '0.0.0.0' || config.host === '::' ? 'localhost' : config.host;
  const url = `http://${host.includes(':') ? `[${host}]` : host}:${config.port}`;
  if (servesWebApp) {
    app.log.info(`App disponível em ${url}`);
  } else {
    app.log.warn(
      `Build do app não encontrado em ${config.webAppDir}: servindo só a API em ${url}/api. ` +
        'Gere o build com "flutter build web --release --dart-define=API_MODE=http" na pasta app.',
    );
  }
  return { app, pool, url, servesWebApp, close };
}
