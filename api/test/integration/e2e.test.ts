import bcrypt from 'bcryptjs';
import type { FastifyInstance } from 'fastify';
import type pg from 'pg';
import request from 'supertest';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp } from '../../src/app.js';
import { createTestPool } from '../helpers/database.js';
import { resetData } from '../helpers/fixtures.js';

const OWNER_EMAIL = 'dono@tennishub.com';
const OWNER_PASSWORD = 'SenhaForte@2026';

type Slot = { startsAt: string; status: string };
type Court = { courtId: number; courtName: string; slots: Slot[] };

/**
 * Ponta a ponta na API (#30): o proprietário cria a quadra e os horários, o
 * cliente consulta, reserva e cancela, e o relatório mostra o que aconteceu.
 */
describe('Fluxo completo da API (#30)', () => {
  let pool: pg.Pool;
  let app: FastifyInstance | null = null;
  // Segunda-feira, 07/01/2030, 8h em São Paulo. O teste avança o relógio.
  let now = Date.parse('2030-01-07T08:00:00-03:00');

  beforeAll(() => {
    pool = createTestPool();
  });

  beforeEach(async () => {
    await resetData(pool);
    await pool.query('INSERT INTO owners (name, email, password_hash) VALUES ($1, $2, $3)', [
      'Proprietário',
      OWNER_EMAIL,
      await bcrypt.hash(OWNER_PASSWORD, 4),
    ]);
    app = await buildApp({ db: pool, sessionSecret: 'x'.repeat(32), now: () => now });
    await app.ready();
  });

  afterEach(async () => {
    await app?.close();
    app = null;
  });

  afterAll(async () => {
    await pool.end();
  });

  it('quadra → horários → consulta → reserva → cancelamento → sessão expirada → relatório', async () => {
    const server = app!.server;

    const signIn = async () => {
      const login = await request(server)
        .post('/api/auth/login')
        .send({ email: OWNER_EMAIL, password: OWNER_PASSWORD });
      expect(login.status).toBe(200);
      return { Authorization: `Bearer ${login.body.token as string}` };
    };

    // 1. Proprietário entra e cadastra a quadra (HU18).
    let auth = await signIn();

    const created = await request(server)
      .post('/api/owner/courts')
      .set(auth)
      .send({ name: 'Quadra Saibro', hourlyPriceCents: 9000 });
    expect(created.status).toBe(201);
    const courtId = created.body.court.id as number;

    // 2. Horário de funcionamento: todos os dias, das 8h às 12h.
    const hours = await request(server)
      .post(`/api/owner/courts/${courtId}/opening-hours`)
      .set(auth)
      .send({
        validFrom: '2030-01-07',
        ranges: [0, 1, 2, 3, 4, 5, 6].map((weekday) => ({ weekday, startHour: 8, endHour: 12 })),
      });
    expect(hours.status).toBe(200);

    // 3. Cliente consulta a terça-feira, sem login (HU04).
    const grid = await request(server).get('/api/availability?date=2030-01-08');
    expect(grid.status).toBe(200);
    const court = (grid.body.courts as Court[]).find((item) => item.courtId === courtId)!;
    expect(court.slots.map((slot) => slot.status)).toEqual(['free', 'free', 'free', 'free']);

    // 4. Reserva duas horas, de 1 hora cada (HU05, cenário 1).
    const customer = { customerName: 'Joana Prado', customerPhone: '(31) 98888-1111' };
    const first = await request(server)
      .post('/api/bookings')
      .send({ courtId, startsAt: '2030-01-08T09:00:00-03:00', ...customer });
    const second = await request(server)
      .post('/api/bookings')
      .send({ courtId, startsAt: '2030-01-08T10:00:00-03:00', ...customer });
    expect(first.status).toBe(201);
    expect(second.status).toBe(201);
    expect(Date.parse(first.body.booking.endsAt) - Date.parse(first.body.booking.startsAt)).toBe(
      60 * 60 * 1000,
    );

    // O horário reservado aparece ocupado para os outros clientes (HU05, cenário 2).
    const busy = await request(server).get('/api/availability?date=2030-01-08');
    const busySlots = (busy.body.courts as Court[]).find((item) => item.courtId === courtId)!.slots;
    expect(busySlots.map((slot) => slot.status)).toEqual(['free', 'busy', 'busy', 'free']);

    // 5. Cancela a segunda reserva com código e telefone (HU05, cenário 4).
    const cancel = await request(server)
      .post('/api/bookings/cancel')
      .send({ code: second.body.booking.code, phone: '31988881111' });
    expect(cancel.status).toBe(200);
    expect(cancel.body.booking.status).toBe('cancelled');
    const freed = await request(server).get('/api/availability?date=2030-01-08');
    expect(
      (freed.body.courts as Court[]).find((item) => item.courtId === courtId)!.slots[2]!.status,
    ).toBe('free');

    // 6. O proprietário vê os agendamentos do dia (HU09).
    const list = await request(server).get('/api/owner/bookings?date=2030-01-08').set(auth);
    expect(list.body.total).toBe(2);

    // 7. No dia seguinte a sessão expirou por inatividade (HU01, cenário 3)...
    now = Date.parse('2030-01-09T08:00:00-03:00');
    const expired = await request(server).get('/api/owner/bookings').set(auth);
    expect(expired.status).toBe(401);

    // ...e, depois de entrar de novo, o relatório traz só a locação realizada (HU11).
    auth = await signIn();
    const report = await request(server)
      .get('/api/owner/reports/rentals?from=2030-01-01&to=2030-01-31')
      .set(auth);
    expect(report.status).toBe(200);
    expect(report.body.rentals).toHaveLength(1);
    expect(report.body.rentals[0]).toMatchObject({
      courtId,
      clientName: 'Joana Prado',
      clientPhone: '31988881111',
      valueCents: 9000,
    });
    expect(report.body.totals).toEqual({ count: 1, hours: 1, valueCents: 9000 });

    const pdf = await request(server)
      .get('/api/owner/reports/rentals.pdf?from=2030-01-01&to=2030-01-31')
      .set(auth);
    expect(pdf.status).toBe(200);
    expect(pdf.headers['content-type']).toContain('application/pdf');
  });
});
