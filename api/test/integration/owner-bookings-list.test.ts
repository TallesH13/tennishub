import bcrypt from 'bcryptjs';
import type { FastifyInstance } from 'fastify';
import type pg from 'pg';
import request from 'supertest';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp } from '../../src/app.js';
import { createTestPool } from '../helpers/database.js';
import { createCourt, insertBooking, resetData } from '../helpers/fixtures.js';

// Quinta-feira, 10/01/2030, 12:30 em São Paulo.
const NOW = Date.parse('2030-01-10T12:30:00-03:00');
const OWNER_EMAIL = 'proprietario@tennishub.com';
const OWNER_PASSWORD = 'SenhaForte@2026';

type ListedBooking = {
  id: number;
  code: string;
  courtId: number;
  courtName: string;
  startsAt: string;
  customerName: string;
  customerPhone: string;
  status: string;
  relocationReason: string | null;
};

type ListResponse = {
  bookings: ListedBooking[];
  total: number;
  page: number;
  pageSize: number;
};

describe('Consulta de agendamentos pelo proprietário (RF08, #18)', () => {
  let pool: pg.Pool;
  let app: FastifyInstance | null = null;
  let token = '';
  let court1 = 0;
  let court2 = 0;

  const list = (query = '', auth = true) => {
    const req = request(app!.server).get(`/api/owner/bookings${query}`);
    return auth ? req.set('Authorization', `Bearer ${token}`) : req;
  };

  const codes = (body: ListResponse) => body.bookings.map((booking) => booking.code);

  beforeAll(() => {
    pool = createTestPool();
  });

  beforeEach(async () => {
    await resetData(pool);
    await pool.query('INSERT INTO owners (name, email, password_hash) VALUES ($1, $2, $3)', [
      'Proprietário TennisHub',
      OWNER_EMAIL,
      await bcrypt.hash(OWNER_PASSWORD, 4),
    ]);
    court1 = await createCourt(pool, 'Quadra 1');
    court2 = await createCourt(pool, 'Quadra 2');

    // Ontem, hoje e os próximos dias, em duas quadras e com clientes diferentes.
    const rows = [
      { code: 'AAAAAAA2', courtId: court1, startsAt: '2030-01-09T10:00:00-03:00' },
      {
        code: 'BBBBBBB2',
        courtId: court1,
        startsAt: '2030-01-10T18:00:00-03:00',
        name: 'João Araújo',
        phone: '31988887777',
      },
      { code: 'CCCCCCC2', courtId: court2, startsAt: '2030-01-10T09:00:00-03:00' },
      {
        code: 'DDDDDDD2',
        courtId: court2,
        startsAt: '2030-01-11T20:00:00-03:00',
        name: 'Conceição Lima',
        phone: '11955554444',
      },
      { code: 'EEEEEEE2', courtId: court1, startsAt: '2030-01-12T08:00:00-03:00' },
    ];
    for (const row of rows) await insertBooking(pool, row);
    await pool.query(
      `UPDATE bookings SET status = 'cancelled', cancelled_at = now(), cancelled_by = 'customer'
       WHERE code = 'EEEEEEE2'`,
    );
    await pool.query(
      `UPDATE bookings SET relocation_reason = 'Chuva na Quadra 1' WHERE code = 'DDDDDDD2'`,
    );

    app = await buildApp({ db: pool, sessionSecret: 'x'.repeat(32), now: () => NOW });
    await app.ready();
    const login = await request(app.server)
      .post('/api/auth/login')
      .send({ email: OWNER_EMAIL, password: OWNER_PASSWORD });
    token = login.body.token as string;
    expect(token).toBeTruthy();
  });

  afterEach(async () => {
    await app?.close();
    app = null;
  });

  afterAll(async () => {
    await pool.end();
  });

  it('sem filtros, lista de hoje em diante em ordem de data e hora, com todos os campos', async () => {
    const response = await list();

    expect(response.status).toBe(200);
    const body = response.body as ListResponse;
    expect(codes(body)).toEqual(['CCCCCCC2', 'BBBBBBB2', 'DDDDDDD2', 'EEEEEEE2']);
    expect(body).toMatchObject({ total: 4, page: 1, pageSize: 50 });
    expect(body.bookings[2]).toMatchObject({
      courtId: court2,
      courtName: 'Quadra 2',
      startsAt: '2030-01-11T23:00:00.000Z',
      customerName: 'Conceição Lima',
      customerPhone: '11955554444',
      status: 'confirmed',
      relocationReason: 'Chuva na Quadra 1',
    });
  });

  it('filtra por um dia (parâmetro usado pelo app)', async () => {
    const response = await list('?date=2030-01-09');

    expect(codes(response.body as ListResponse)).toEqual(['AAAAAAA2']);
  });

  it('filtra por período, incluindo o dia final', async () => {
    const response = await list('?from=2030-01-09&to=2030-01-10');

    expect(codes(response.body as ListResponse)).toEqual(['AAAAAAA2', 'CCCCCCC2', 'BBBBBBB2']);
  });

  it('filtra por quadra', async () => {
    const response = await list(`?courtId=${court2}`);

    expect(codes(response.body as ListResponse)).toEqual(['CCCCCCC2', 'DDDDDDD2']);
  });

  it('filtra por status', async () => {
    const response = await list('?status=cancelled');

    expect(codes(response.body as ListResponse)).toEqual(['EEEEEEE2']);
  });

  it('busca por parte do nome sem diferenciar maiúsculas nem acentos', async () => {
    for (const term of ['joao', 'ARAUJO', 'Araújo', 'conceicao']) {
      const response = await list(`?client=${encodeURIComponent(term)}`);
      expect(response.status).toBe(200);
      expect((response.body as ListResponse).total).toBe(1);
    }
    const accented = await list(`?client=${encodeURIComponent('joão')}`);
    expect(codes(accented.body as ListResponse)).toEqual(['BBBBBBB2']);
  });

  it('busca por telefone em qualquer formatação', async () => {
    for (const term of ['31988887777', '(31) 98888-7777', '98888-7777']) {
      const response = await list(`?client=${encodeURIComponent(term)}`);
      expect(codes(response.body as ListResponse)).toEqual(['BBBBBBB2']);
    }
  });

  it('não trata % e _ da busca como curinga', async () => {
    const response = await list(`?client=${encodeURIComponent('%')}`);

    expect((response.body as ListResponse).total).toBe(0);
  });

  it('combina todos os filtros ativos', async () => {
    const match = await list(
      `?from=2030-01-10&to=2030-01-11&courtId=${court1}&status=confirmed&client=joao`,
    );
    expect(codes(match.body as ListResponse)).toEqual(['BBBBBBB2']);

    const otherCourt = await list(`?from=2030-01-10&to=2030-01-11&courtId=${court2}&client=joao`);
    expect((otherCourt.body as ListResponse).total).toBe(0);
  });

  it('sem resultados devolve lista vazia e total zero', async () => {
    const response = await list('?date=2030-02-01');

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ bookings: [], total: 0, page: 1, pageSize: 50 });
  });

  it('pagina os resultados e informa o total', async () => {
    const first = await list('?from=2030-01-01&pageSize=2');
    const second = await list('?from=2030-01-01&pageSize=2&page=2');
    const beyond = await list('?from=2030-01-01&pageSize=2&page=9');

    expect(codes(first.body as ListResponse)).toEqual(['AAAAAAA2', 'CCCCCCC2']);
    expect(codes(second.body as ListResponse)).toEqual(['BBBBBBB2', 'DDDDDDD2']);
    expect(first.body).toMatchObject({ total: 5, page: 1, pageSize: 2 });
    expect(beyond.body).toEqual({ bookings: [], total: 5, page: 9, pageSize: 2 });
  });

  it('ignora parâmetros vazios', async () => {
    const response = await list('?date=2030-01-09&courtId=&status=&client=');

    expect(codes(response.body as ListResponse)).toEqual(['AAAAAAA2']);
  });

  it.each([
    ['?date=2030-13-01', 'date'],
    ['?from=2030-01-10&to=2030-01-09', 'to'],
    ['?date=2030-01-10&from=2030-01-01', 'date'],
    ['?status=pending', 'status'],
    ['?courtId=abc', 'courtId'],
    ['?page=0', 'page'],
    ['?pageSize=500', 'pageSize'],
  ])('recusa filtro inválido %s com 422', async (query, field) => {
    const response = await list(query);

    expect(response.status).toBe(422);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
    expect(response.body.error.details.map((d: { field: string }) => d.field)).toContain(field);
  });

  it('exige login: sem credencial devolve 401 sem dados pessoais', async () => {
    const response = await list('', false);

    expect(response.status).toBe(401);
    expect(JSON.stringify(response.body)).not.toContain('31988887777');
  });
});
