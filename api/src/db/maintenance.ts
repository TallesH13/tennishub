import { fileURLToPath } from 'node:url';
import type pg from 'pg';
import { loadEnvFile } from '../config/env.js';
import { describeConnection } from './connection.js';
import { createPool } from './pool.js';
import { ownerFromEnv, seed } from './seed.js';

export type DatabaseCheck = {
  host: string;
  database: string;
  isNeon: boolean;
  /** Primeira consulta: no plano gratuito do Neon, inclui o tempo de "acordar" o banco. */
  firstQueryMs: number;
  /** Segunda consulta, com o banco já acordado. */
  secondQueryMs: number;
};

async function timedPing(pool: pg.Pool): Promise<number> {
  const started = performance.now();
  await pool.query('SELECT 1');
  return Math.round(performance.now() - started);
}

/** Confere a conexão e "acorda" o banco do Neon antes da apresentação (#33). */
export async function checkDatabase(pool: pg.Pool, url: string): Promise<DatabaseCheck> {
  const { host, database, isNeon } = describeConnection(url);
  const firstQueryMs = await timedPing(pool);
  const secondQueryMs = await timedPing(pool);
  return { host, database, isNeon, firstQueryMs, secondQueryMs };
}

// Apaga os dados de todas as tabelas, menos o controle de migrations, e zera os ids.
const TRUNCATE_ALL_DATA = `
  DO $$
  DECLARE tables text;
  BEGIN
    SELECT string_agg(format('%I.%I', schemaname, tablename), ', ')
      INTO tables
      FROM pg_tables
     WHERE schemaname = 'public' AND tablename <> 'pgmigrations';
    IF tables IS NOT NULL THEN
      EXECUTE 'TRUNCATE ' || tables || ' RESTART IDENTITY CASCADE';
    END IF;
  END $$`;

/** Volta o banco ao estado de demonstração: tabelas vazias e dados de exemplo do seed. */
export async function resetDatabase(pool: pg.Pool): Promise<void> {
  await pool.query(TRUNCATE_ALL_DATA);
}

export function describeCheck(check: DatabaseCheck): string {
  const where = `${check.isNeon ? 'Neon' : 'PostgreSQL'} ${check.host}/${check.database}`;
  return `${where}: primeira consulta em ${check.firstQueryMs} ms, segunda em ${check.secondQueryMs} ms`;
}

// Linha de comando: `npm run db:check` e `npm run db:reset -- --yes`.
if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  loadEnvFile();
  const command = process.argv[2];
  const url = process.env.DATABASE_URL_DIRECT || process.env.DATABASE_URL;
  if (!url) {
    console.error('Defina DATABASE_URL no .env.');
    process.exit(1);
  }

  const pool = createPool(url);
  try {
    if (command === 'check') {
      console.log(describeCheck(await checkDatabase(pool, url)));
    } else if (command === 'reset') {
      if (!process.argv.includes('--yes')) {
        const { host, database } = describeConnection(url);
        console.error(
          `Isto APAGA todos os dados de ${host}/${database} e recria os dados de exemplo.\n` +
            'Para confirmar, rode: npm run db:reset -- --yes',
        );
        process.exitCode = 1;
      } else {
        await resetDatabase(pool);
        const result = await seed(pool, ownerFromEnv());
        console.log(
          `Banco zerado: ${result.courtsCreated} quadra(s) e ${result.bookingsCreated} reserva(s) de exemplo recriadas.`,
        );
      }
    } else {
      console.error('Uso: tsx src/db/maintenance.ts check | reset --yes');
      process.exitCode = 1;
    }
  } catch (error: unknown) {
    console.error(error instanceof Error ? error.message : error);
    process.exitCode = 1;
  } finally {
    await pool.end();
  }
}
