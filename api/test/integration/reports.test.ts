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

type Report = {
  from: string;
  to: string;
  rentals: {
    id: number;
    startsAt: string;
    courtId: number;
    courtName: string;
    clientName: string;
    clientPhone: string;
    valueCents: number | null;
  }[];
  totals: { count: number; hours: number; valueCents: number | null };
  byCourt: { courtId: number; courtName: string; count: number; valueCents: number | null }[];
};

describe('Relatório de locações (RF10, #20)', () => {
  let pool: pg.Pool;
  let app: FastifyInstance | null = null;
  let token = '';
  let court1 = 0;
  let court2 = 0;

  const get = (path: string, auth = true) => {
    const req = request(app!.server).get(`/api/owner/reports/${path}`);
    return auth ? req.set('Authorization', `Bearer ${token}`) : req;
  };

  const report = async (query: string) => {
    const response = await get(`rentals${query}`);
    expect(response.status).toBe(200);
    return response.body as Report;
  };

  const pdf = (query: string) =>
    get(`rentals.pdf${query}`)
      .buffer(true)
      .parse((res, done) => {
        const chunks: Buffer[] = [];
        res.on('data', (chunk: Buffer) => chunks.push(chunk));
        res.on('end', () => done(null, Buffer.concat(chunks)));
      });

  const names = (body: Report) => body.rentals.map((rental) => rental.clientName);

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
    // D04: só a Quadra 1 tem valor por hora.
    await pool.query('UPDATE courts SET hourly_price = 80 WHERE id = $1', [court1]);

    const rows = [
      // Realizadas em janeiro.
      {
        code: 'AAAAAAA2',
        courtId: court1,
        startsAt: '2030-01-05T10:00:00-03:00',
        name: 'Ana Souza',
      },
      {
        code: 'BBBBBBB2',
        courtId: court2,
        startsAt: '2030-01-06T19:00:00-03:00',
        name: 'João Araújo',
        phone: '31988887777',
      },
      {
        code: 'CCCCCCC2',
        courtId: court1,
        startsAt: '2030-01-10T11:00:00-03:00',
        name: 'Bruno Lima',
      },
      // Cancelada, em andamento (termina 13h) e futura: ficam de fora.
      {
        code: 'DDDDDDD2',
        courtId: court1,
        startsAt: '2030-01-08T09:00:00-03:00',
        name: 'Carla Dias',
      },
      {
        code: 'EEEEEEE2',
        courtId: court1,
        startsAt: '2030-01-10T12:00:00-03:00',
        name: 'Davi Reis',
      },
      {
        code: 'FFFFFFF2',
        courtId: court2,
        startsAt: '2030-01-12T08:00:00-03:00',
        name: 'Eva Melo',
      },
      // 31/12 às 23h em São Paulo já é 01/01 em UTC: conta em dezembro.
      {
        code: 'GGGGGGG2',
        courtId: court1,
        startsAt: '2029-12-31T23:00:00-03:00',
        name: 'Fábio Rosa',
      },
    ];
    for (const row of rows) await insertBooking(pool, row);
    await pool.query(
      `UPDATE bookings SET status = 'cancelled', cancelled_at = now(), cancelled_by = 'owner',
         cancellation_reason = 'Chuva'
       WHERE code = 'DDDDDDD2'`,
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

  it('lista só as confirmadas que já terminaram, com os dados do cliente e o valor', async () => {
    const body = await report('?from=2030-01-01&to=2030-01-31');

    expect(names(body)).toEqual(['Ana Souza', 'João Araújo', 'Bruno Lima']);
    expect(body.rentals[1]).toEqual({
      id: expect.any(Number),
      startsAt: '2030-01-06T22:00:00.000Z',
      courtId: court2,
      courtName: 'Quadra 2',
      clientName: 'João Araújo',
      clientPhone: '31988887777',
      valueCents: null,
    });
    expect(body.rentals[0]!.valueCents).toBe(8000);
  });

  it('calcula os totais gerais e por quadra', async () => {
    const body = await report('?from=2030-01-01&to=2030-01-31');

    expect(body.totals).toEqual({ count: 3, hours: 3, valueCents: 16000 });
    expect(body.byCourt).toEqual([
      { courtId: court1, courtName: 'Quadra 1', count: 2, hours: 2, valueCents: 16000 },
      { courtId: court2, courtName: 'Quadra 2', count: 1, hours: 1, valueCents: null },
    ]);
  });

  it('usa o dia do jogo em São Paulo para o período', async () => {
    const december = await report('?from=2029-12-01&to=2029-12-31');

    expect(names(december)).toEqual(['Fábio Rosa']);
  });

  it('período sem locações devolve relatório vazio com totais zerados', async () => {
    const body = await report('?from=2029-06-01&to=2029-06-30');

    expect(body.rentals).toEqual([]);
    expect(body.totals).toEqual({ count: 0, hours: 0, valueCents: null });
    expect(body.byCourt).toEqual([]);
  });

  it('filtra por cliente (nome sem acento ou telefone formatado) e por quadra', async () => {
    expect(names(await report('?from=2030-01-01&to=2030-01-31&client=joao'))).toEqual([
      'João Araújo',
    ]);
    expect(
      names(
        await report(`?from=2030-01-01&to=2030-01-31&client=${encodeURIComponent('(31) 98888')}`),
      ),
    ).toEqual(['João Araújo']);
    expect(names(await report(`?from=2030-01-01&to=2030-01-31&courtId=${court1}`))).toEqual([
      'Ana Souza',
      'Bruno Lima',
    ]);
  });

  it('aceita período de exatamente 1 ano', async () => {
    const response = await get('rentals?from=2029-01-10&to=2030-01-10');

    expect(response.status).toBe(200);
  });

  it.each([
    ['?from=2030-01-31&to=2030-01-01', 'to'],
    ['?from=2029-01-01&to=2030-01-02', 'to'],
    ['?to=2030-01-31', 'from'],
    ['?from=2030-02-30&to=2030-03-01', 'from'],
    ['?from=2030-01-01&to=2030-01-31&courtId=x', 'courtId'],
  ])('recusa período ou filtro inválido %s com 422', async (query, field) => {
    const response = await get(`rentals${query}`);

    expect(response.status).toBe(422);
    expect(response.body.error.details.map((d: { field: string }) => d.field)).toContain(field);
  });

  it('quadra inexistente devolve 404', async () => {
    const response = await get('rentals?from=2030-01-01&to=2030-01-31&courtId=999');

    expect(response.status).toBe(404);
  });

  it('exporta o mesmo relatório em PDF com cabeçalho, tabela e totais', async () => {
    const response = await pdf('?from=2030-01-01&to=2030-01-31');

    expect(response.status).toBe(200);
    expect(response.headers['content-type']).toContain('application/pdf');
    expect(response.headers['content-disposition']).toBe(
      'attachment; filename="relatorio-locacoes-2030-01-01-a-2030-01-31.pdf"',
    );
    const text = (response.body as Buffer).toString('latin1');
    expect(text.startsWith('%PDF-1.4')).toBe(true);
    expect(text.trimEnd().endsWith('%%EOF')).toBe(true);
    for (const expected of [
      'Relatório de locações',
      'Período: 01/01/2030 a 31/01/2030',
      'Emitido em: 10/01/2030 12:30',
      'João Araújo',
      // No PDF, os parênteses do texto vão escapados.
      '\\(31\\) 98888-7777',
      '06/01/2030 19:00',
      'R$ 80,00',
      'Total geral',
      '3 locações | 3 horas | R$ 160,00',
    ]) {
      expect(text).toContain(expected);
    }
    expect(text).not.toContain('Carla Dias');
    expect(text).not.toContain('Eva Melo');
  });

  it('PDF de período sem locações informa que não há dados', async () => {
    const response = await pdf('?from=2029-06-01&to=2029-06-30');

    expect(response.status).toBe(200);
    expect((response.body as Buffer).toString('latin1')).toContain('Nenhuma locação no período.');
  });

  it('PDF com período inválido devolve 422 em JSON', async () => {
    const response = await get('rentals.pdf?from=2030-01-31&to=2030-01-01');

    expect(response.status).toBe(422);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
  });

  it('exige login, pois traz dados pessoais', async () => {
    for (const path of [
      'rentals?from=2030-01-01&to=2030-01-31',
      'rentals.pdf?from=2030-01-01&to=2030-01-31',
    ]) {
      const response = await get(path, false);
      expect(response.status).toBe(401);
      expect(JSON.stringify(response.body)).not.toContain('Araújo');
    }
  });
});
