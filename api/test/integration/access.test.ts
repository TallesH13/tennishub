import bcrypt from 'bcryptjs';
import type { FastifyInstance } from 'fastify';
import type pg from 'pg';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { buildApp } from '../../src/app.js';
import { createTestPool } from '../helpers/database.js';
import { createCourt, insertBooking, resetData } from '../helpers/fixtures.js';

type Route = { method: string; path: string };

/**
 * Lê todas as rotas registradas no Fastify. Assim, uma rota nova do
 * proprietário entra no teste sozinha, sem ninguém lembrar de incluí-la.
 */
export function listRoutes(app: FastifyInstance): Route[] {
  const routes: Route[] = [];
  const stack: string[] = [];
  for (const line of app.printRoutes({ commonPrefix: false }).split('\n')) {
    const match = /── (\S+) \(([^)]+)\)/.exec(line);
    if (!match) continue;
    // Cada nível da árvore ocupa 4 caracteres, depois do primeiro ramo (├ ou └).
    const depth = (line.indexOf('── ') - 1) / 4;
    stack.length = depth;
    const path = (stack[depth - 1] ?? '') + match[1]!;
    stack[depth] = path;
    for (const method of match[2]!.split(', ')) {
      if (method !== 'HEAD') routes.push({ method, path });
    }
  }
  return routes;
}

const CUSTOMER_NAME = 'Beatriz Sigilosa';
const CUSTOMER_PHONE = '31977776666';

describe('Controle de acesso e privacidade das rotas (#30, RNF07)', () => {
  let pool: pg.Pool;
  let app: FastifyInstance;
  let routes: Route[];
  let bookingCode = '';
  let courtId = 0;

  beforeAll(async () => {
    pool = createTestPool();
    await resetData(pool);
    await pool.query('INSERT INTO owners (name, email, password_hash) VALUES ($1, $2, $3)', [
      'Proprietário',
      'dono@tennishub.com',
      await bcrypt.hash('SenhaForte@2026', 4),
    ]);
    courtId = await createCourt(pool, 'Quadra 1');
    bookingCode = 'K7M4QX9R';
    await insertBooking(pool, {
      code: bookingCode,
      courtId,
      startsAt: '2030-01-10T10:00:00-03:00',
      name: CUSTOMER_NAME,
      phone: CUSTOMER_PHONE,
    });

    app = await buildApp({ db: pool, sessionSecret: 'x'.repeat(32) });
    await app.ready();
    routes = listRoutes(app);
  });

  afterAll(async () => {
    await app.close();
    await pool.end();
  });

  it('encontra as rotas do proprietário', () => {
    const owner = routes.filter((route) => route.path.startsWith('/api/owner/'));

    expect(owner.length).toBeGreaterThanOrEqual(15);
    expect(owner).toContainEqual({ method: 'GET', path: '/api/owner/bookings' });
    expect(owner).toContainEqual({ method: 'GET', path: '/api/owner/reports/rentals.pdf' });
  });

  it('todas as rotas do proprietário respondem 401 sem credencial, sem dados pessoais', async () => {
    const protectedRoutes = routes.filter(
      (route) =>
        route.path.startsWith('/api/owner/') ||
        route.path === '/api/auth/me' ||
        route.path === '/api/auth/logout',
    );

    for (const route of protectedRoutes) {
      const path = route.path.replace(/:[^/]+/g, '1');
      for (const auth of [undefined, 'Bearer token-invalido']) {
        const req = request(app.server)[route.method.toLowerCase() as 'get'](path);
        const response = await (auth ? req.set('Authorization', auth) : req).send({});

        expect(response.status, `${route.method} ${path} (${auth ?? 'sem token'})`).toBe(401);
        const body = JSON.stringify(response.body);
        expect(body).not.toContain(CUSTOMER_NAME);
        expect(body).not.toContain(CUSTOMER_PHONE);
        expect(body).not.toContain(bookingCode);
      }
    }
  });

  it('as consultas públicas não mostram nome, telefone nem código de ninguém', async () => {
    for (const path of [
      '/api/courts',
      '/api/courts?date=2030-01-10',
      `/api/courts/${courtId}/slots?date=2030-01-10`,
      '/api/availability?date=2030-01-10',
      '/api/health',
    ]) {
      const response = await request(app.server).get(path);
      const body = JSON.stringify(response.body);

      expect(body, path).not.toContain(CUSTOMER_NAME);
      expect(body, path).not.toContain(CUSTOMER_PHONE);
      expect(body, path).not.toContain(bookingCode);
    }
  });

  it('a busca por código não revela se o telefone ou o código existe', async () => {
    const wrongPhone = await request(app.server)
      .post('/api/bookings/lookup')
      .send({ code: bookingCode, phone: '31900000000' });
    const wrongCode = await request(app.server)
      .post('/api/bookings/lookup')
      .send({ code: 'ABCDEFGH', phone: CUSTOMER_PHONE });

    expect(wrongPhone.status).toBe(404);
    expect(wrongCode.status).toBe(404);
    expect(wrongPhone.body).toEqual(wrongCode.body);
    expect(JSON.stringify(wrongPhone.body)).not.toContain(CUSTOMER_NAME);
  });

  it('nenhuma rota pública além das listadas foi criada sem revisão', () => {
    const publicRoutes = routes
      .filter(
        (route) =>
          route.path.startsWith('/api/') &&
          !route.path.startsWith('/api/owner/') &&
          route.path !== '/api/auth/me' &&
          route.path !== '/api/auth/logout',
      )
      .map((route) => `${route.method} ${route.path}`)
      .sort();

    // Rota pública nova: confira se não expõe dados pessoais e inclua aqui.
    expect(publicRoutes).toEqual(
      [
        'GET /api/availability',
        'GET /api/courts',
        'GET /api/courts/:id/slots',
        'GET /api/health',
        'POST /api/auth/login',
        'POST /api/bookings',
        'POST /api/bookings/cancel',
        'POST /api/bookings/lookup',
        'POST /api/bookings/reschedule',
      ].sort(),
    );
  });
});
