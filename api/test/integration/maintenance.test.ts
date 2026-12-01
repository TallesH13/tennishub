import type pg from 'pg';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { checkDatabase, resetDatabase } from '../../src/db/maintenance.js';
import { seed } from '../../src/db/seed.js';
import { createTestPool, testDatabaseUrl } from '../helpers/database.js';
import { createCourt, insertBooking, resetData } from '../helpers/fixtures.js';

const OWNER = { name: 'Proprietário', email: 'dono@tennishub.com', password: 'SenhaForte@2026' };

const COUNT_ROWS = {
  courts: 'SELECT count(*) FROM courts',
  bookings: 'SELECT count(*) FROM bookings',
  pgmigrations: 'SELECT count(*) FROM pgmigrations',
} as const;

async function count(pool: pg.Pool, table: keyof typeof COUNT_ROWS): Promise<number> {
  const { rows } = await pool.query<{ count: string }>(COUNT_ROWS[table]);
  return Number(rows[0]!.count);
}

describe('Manutenção do banco para a apresentação (#33)', () => {
  let pool: pg.Pool;

  beforeAll(() => {
    pool = createTestPool();
  });

  beforeEach(async () => {
    await resetData(pool);
  });

  afterAll(async () => {
    await pool.end();
  });

  it('confere a conexão e mede as duas primeiras consultas', async () => {
    const check = await checkDatabase(pool, testDatabaseUrl());

    expect(check.database).toMatch(/_test$/);
    expect(check.firstQueryMs).toBeGreaterThanOrEqual(0);
    expect(check.secondQueryMs).toBeGreaterThanOrEqual(0);
  });

  it('zera os dados, mantém as migrations e o seed recria os exemplos', async () => {
    const court = await createCourt(pool, 'Quadra apagada');
    await insertBooking(pool, {
      code: 'AAAAAAA2',
      courtId: court,
      startsAt: '2030-01-10T10:00:00-03:00',
    });
    const migrationsBefore = await count(pool, 'pgmigrations');

    await resetDatabase(pool);

    expect(await count(pool, 'courts')).toBe(0);
    expect(await count(pool, 'bookings')).toBe(0);
    expect(await count(pool, 'pgmigrations')).toBe(migrationsBefore);

    const result = await seed(pool, OWNER);
    expect(result.courtsCreated).toBe(3);
    // Os ids recomeçam do 1 depois do reset.
    const { rows } = await pool.query<{ id: string }>('SELECT min(id) AS id FROM courts');
    expect(rows[0]!.id).toBe('1');
  });
});
