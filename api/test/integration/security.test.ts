import { Writable } from 'node:stream';
import bcrypt from 'bcryptjs';
import type { FastifyInstance } from 'fastify';
import type pg from 'pg';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { buildApp } from '../../src/app.js';
import { createTestPool } from '../helpers/database.js';
import { resetData } from '../helpers/fixtures.js';

const PHONE = '31977776666';
const PASSWORD = 'SenhaForte@2026';

describe('Segurança e privacidade (#32, RNF05, RNF07)', () => {
  let pool: pg.Pool;
  let app: FastifyInstance;
  const logLines: string[] = [];

  beforeAll(async () => {
    pool = createTestPool();
    await resetData(pool);
    await pool.query('INSERT INTO owners (name, email, password_hash) VALUES ($1, $2, $3)', [
      'Proprietário',
      'dono@tennishub.com',
      await bcrypt.hash(PASSWORD, 4),
    ]);

    // Guarda tudo o que a API escreveria no log.
    const stream = new Writable({
      write(chunk: Buffer, _encoding, done) {
        logLines.push(chunk.toString());
        done();
      },
    });
    app = await buildApp(
      { db: pool, sessionSecret: 'x'.repeat(32) },
      { logger: { level: 'info', stream } },
    );
    await app.ready();
  });

  afterAll(async () => {
    await app.close();
    await pool.end();
  });

  it('o log não guarda senha, token, telefone nem os filtros da URL', async () => {
    const login = await request(app.server)
      .post('/api/auth/login')
      .send({ email: 'dono@tennishub.com', password: PASSWORD });
    const token = login.body.token as string;
    await request(app.server)
      .get(`/api/owner/bookings?client=${PHONE}`)
      .set('Authorization', `Bearer ${token}`);
    await request(app.server)
      .get(`/api/owner/reports/rentals?from=2030-01-01&to=2030-01-31&client=Joana`)
      .set('Authorization', `Bearer ${token}`);
    await request(app.server).post('/api/bookings/lookup').send({ code: 'K7M4QX9R', phone: PHONE });

    const log = logLines.join('');
    expect(log).toContain('/api/owner/bookings');
    expect(log).not.toContain(PHONE);
    expect(log).not.toContain('Joana');
    expect(log).not.toContain(PASSWORD);
    expect(log).not.toContain(token);
    expect(log).not.toContain('client=');
  });

  it('respostas da API têm cabeçalhos de segurança e não ficam em cache', async () => {
    for (const path of ['/api/health', '/api/courts', '/api/owner/bookings']) {
      const response = await request(app.server).get(path);

      expect(response.headers['x-content-type-options'], path).toBe('nosniff');
      expect(response.headers['x-frame-options'], path).toBe('DENY');
      expect(response.headers['referrer-policy'], path).toBe('no-referrer');
      expect(response.headers['cache-control'], path).toBe('no-store');
    }
  });

  it('o 404 não repete a query string da URL', async () => {
    const response = await request(app.server).get(`/api/nao-existe?phone=${PHONE}`);

    expect(response.status).toBe(404);
    expect(JSON.stringify(response.body)).not.toContain(PHONE);
  });

  it('o cookie de sessão é HttpOnly e SameSite', async () => {
    const login = await request(app.server)
      .post('/api/auth/login')
      .send({ email: 'dono@tennishub.com', password: PASSWORD });

    const cookie = String(login.headers['set-cookie']);
    expect(cookie).toContain('HttpOnly');
    expect(cookie).toContain('SameSite=Lax');
  });

  it('a senha fica guardada só como hash bcrypt', async () => {
    const { rows } = await pool.query<{ password_hash: string }>(
      'SELECT password_hash FROM owners LIMIT 1',
    );

    expect(rows[0]!.password_hash).toMatch(/^\$2[aby]\$/);
    expect(rows[0]!.password_hash).not.toContain(PASSWORD);
  });
});
