import bcrypt from 'bcryptjs';
import type { FastifyInstance } from 'fastify';
import type pg from 'pg';
import request from 'supertest';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp } from '../../src/app.js';
import { BookingsRepository } from '../../src/modules/bookings/bookings.repository.js';
import { createTestPool } from '../helpers/database.js';
import { resetData } from '../helpers/fixtures.js';

// Quinta-feira, 10/01/2030, 12:30 em São Paulo.
const NOW = Date.parse('2030-01-10T12:30:00-03:00');
const OWNER_EMAIL = 'proprietario@tennishub.com';
const OWNER_PASSWORD = 'SenhaForte@2026';
const PHONE = '31999990000';

type Booking = {
  id: number;
  code: string;
  courtId: number;
  courtName: string;
  startsAt: string;
  customerName: string;
  customerPhone: string;
  status: string;
  needsRelocation: boolean;
  relocationReason: string | null;
  cancelledBy: string | null;
  cancellationReason: string | null;
};

describe('Realocação e cancelamento pelo proprietário (RF09, #19)', () => {
  let pool: pg.Pool;
  let app: FastifyInstance | null = null;
  let token = '';
  let court1 = 0;
  let court2 = 0;

  async function insertCourt(name: string, openFrom = 8, openUntil = 22): Promise<number> {
    const { rows } = await pool.query<{ id: string }>(
      'INSERT INTO courts (name) VALUES ($1) RETURNING id',
      [name],
    );
    const id = Number(rows[0]!.id);
    await pool.query(
      `INSERT INTO availability_rules (court_id, weekday, start_hour, end_hour, valid_from)
       SELECT $1, weekday, $2, $3, '2030-01-01' FROM generate_series(0, 6) AS weekday`,
      [id, openFrom, openUntil],
    );
    return id;
  }

  async function create(startsAt: string, courtId = court1, phone = PHONE): Promise<Booking> {
    const response = await request(app!.server).post('/api/bookings').send({
      courtId,
      startsAt,
      customerName: 'Ana Paula Ribeiro',
      customerPhone: phone,
    });
    expect(response.status).toBe(201);
    return response.body.booking as Booking;
  }

  const relocate = (id: number, body: object, auth = true) => {
    const req = request(app!.server).post(`/api/owner/bookings/${id}/relocate`);
    return (auth ? req.set('Authorization', `Bearer ${token}`) : req).send(body);
  };

  const cancel = (id: number, body: object, auth = true) => {
    const req = request(app!.server).post(`/api/owner/bookings/${id}/cancel`);
    return (auth ? req.set('Authorization', `Bearer ${token}`) : req).send(body);
  };

  const slotStatus = async (courtId: number, date: string, startsAt: string) => {
    const response = await request(app!.server).get(`/api/courts/${courtId}/slots?date=${date}`);
    return (response.body.slots as { startsAt: string; status: string }[]).find(
      (slot) => slot.startsAt === new Date(startsAt).toISOString(),
    )?.status;
  };

  const stored = async (id: number) =>
    (
      await pool.query<{ court_id: string; starts_at: Date; status: string }>(
        'SELECT court_id, starts_at, status FROM bookings WHERE id = $1',
        [id],
      )
    ).rows[0]!;

  const history = (id: number) => new BookingsRepository(pool).listChanges(id);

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
    court1 = await insertCourt('Quadra 1');
    court2 = await insertCourt('Quadra 2');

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

  describe('realocação', () => {
    it('move para outra quadra e dia livres, mantém o código, devolve o contato do cliente e grava o histórico', async () => {
      const booking = await create('2030-01-11T19:00:00-03:00');

      const response = await relocate(booking.id, {
        courtId: court2,
        startsAt: '2030-01-12T10:00:00-03:00',
        reason: '  Manutenção do piso da Quadra 1  ',
      });

      expect(response.status).toBe(200);
      expect(response.body.booking).toMatchObject({
        id: booking.id,
        code: booking.code,
        courtId: court2,
        courtName: 'Quadra 2',
        startsAt: '2030-01-12T13:00:00.000Z',
        status: 'confirmed',
        relocationReason: 'Manutenção do piso da Quadra 1',
        customerName: 'Ana Paula Ribeiro',
        customerPhone: PHONE,
      });
      expect(await slotStatus(court1, '2030-01-11', booking.startsAt)).toBe('free');
      expect(await slotStatus(court2, '2030-01-12', '2030-01-12T10:00:00-03:00')).toBe('busy');

      expect(await history(booking.id)).toEqual([
        expect.objectContaining({
          action: 'relocate',
          changedBy: 'owner',
          previousCourtId: court1,
          previousStartsAt: booking.startsAt,
          newCourtId: court2,
          newStartsAt: '2030-01-12T13:00:00.000Z',
          reason: 'Manutenção do piso da Quadra 1',
        }),
      ]);
    });

    it('não é barrada pelo limite de 2 por dia do cliente', async () => {
      await create('2030-01-12T08:00:00-03:00');
      await create('2030-01-12T09:00:00-03:00');
      const third = await create('2030-01-11T19:00:00-03:00');

      const response = await relocate(third.id, {
        courtId: court1,
        startsAt: '2030-01-12T10:00:00-03:00',
        reason: 'Evento na quadra',
      });

      expect(response.status).toBe(200);
    });

    it('vale mesmo a menos de 2 horas do início e tira a marca de "precisa realocar"', async () => {
      const soon = await create('2030-01-10T14:00:00-03:00');
      await pool.query('UPDATE bookings SET needs_relocation = true WHERE id = $1', [soon.id]);

      const response = await relocate(soon.id, {
        courtId: court2,
        startsAt: '2030-01-10T14:00:00-03:00',
        reason: 'Quadra 1 interditada',
      });

      expect(response.status).toBe(200);
      expect(response.body.booking.needsRelocation).toBe(false);
    });

    it('destino ocupado devolve 409 e a reserva fica como estava, sem histórico', async () => {
      const mine = await create('2030-01-11T19:00:00-03:00');
      await create('2030-01-12T10:00:00-03:00', court2, '31912345678');

      const response = await relocate(mine.id, {
        courtId: court2,
        startsAt: '2030-01-12T10:00:00-03:00',
        reason: 'Manutenção',
      });

      expect(response.status).toBe(409);
      expect(response.body.error.code).toBe('SLOT_UNAVAILABLE');
      const row = await stored(mine.id);
      expect(Number(row.court_id)).toBe(court1);
      expect(row.starts_at.toISOString()).toBe(mine.startsAt);
      expect(await history(mine.id)).toEqual([]);
    });

    it('destino fora da disponibilidade devolve 409 e a reserva fica como estava', async () => {
      const mine = await create('2030-01-11T19:00:00-03:00');

      const response = await relocate(mine.id, {
        courtId: court2,
        startsAt: '2030-01-12T06:00:00-03:00',
        reason: 'Manutenção',
      });

      expect(response.status).toBe(409);
      expect(response.body.error.code).toBe('SLOT_UNAVAILABLE');
      expect((await stored(mine.id)).starts_at.toISOString()).toBe(mine.startsAt);
    });

    it('sem motivo devolve 422 no campo reason', async () => {
      const mine = await create('2030-01-11T19:00:00-03:00');

      const missing = await relocate(mine.id, {
        courtId: court2,
        startsAt: '2030-01-12T10:00:00-03:00',
      });
      const blank = await relocate(mine.id, {
        courtId: court2,
        startsAt: '2030-01-12T10:00:00-03:00',
        reason: '   ',
      });

      for (const response of [missing, blank]) {
        expect(response.status).toBe(422);
        expect(response.body.error.details.map((d: { field: string }) => d.field)).toEqual([
          'reason',
        ]);
      }
      expect(await history(mine.id)).toEqual([]);
    });

    it('reserva inexistente devolve 404', async () => {
      const response = await relocate(999999, {
        courtId: court2,
        startsAt: '2030-01-12T10:00:00-03:00',
        reason: 'Manutenção',
      });
      expect(response.status).toBe(404);
    });

    it('proprietário realocando e cliente reservando o mesmo horário ao mesmo tempo: só um fica com ele (#16)', async () => {
      const mine = await create('2030-01-11T19:00:00-03:00');

      const [ownerResponse, customerResponse] = await Promise.all([
        relocate(mine.id, {
          courtId: court2,
          startsAt: '2030-01-13T10:00:00-03:00',
          reason: 'Manutenção',
        }),
        request(app!.server).post('/api/bookings').send({
          courtId: court2,
          startsAt: '2030-01-13T10:00:00-03:00',
          customerName: 'Bruno Lima',
          customerPhone: '31912345678',
        }),
      ]);

      const statuses = [ownerResponse.status, customerResponse.status];
      expect(statuses.filter((s) => s === 409)).toHaveLength(1);
      expect(statuses.filter((s) => s === 200 || s === 201)).toHaveLength(1);
      const { rows } = await pool.query(
        `SELECT 1 FROM bookings WHERE court_id = $1 AND starts_at = '2030-01-13 10:00-03'
           AND status = 'confirmed'`,
        [court2],
      );
      expect(rows).toHaveLength(1);
    });
  });

  describe('cancelamento', () => {
    it('cancela com motivo, libera o horário e grava o histórico', async () => {
      const booking = await create('2030-01-11T19:00:00-03:00');

      const response = await cancel(booking.id, { reason: 'Chuva forte' });

      expect(response.status).toBe(200);
      expect(response.body.booking).toMatchObject({
        id: booking.id,
        status: 'cancelled',
        cancelledBy: 'owner',
        cancellationReason: 'Chuva forte',
        customerName: 'Ana Paula Ribeiro',
        customerPhone: PHONE,
      });
      expect(await slotStatus(court1, '2030-01-11', booking.startsAt)).toBe('free');
      expect(await history(booking.id)).toEqual([
        expect.objectContaining({
          action: 'cancel',
          changedBy: 'owner',
          previousCourtId: court1,
          previousStartsAt: booking.startsAt,
          newCourtId: null,
          newStartsAt: null,
          reason: 'Chuva forte',
        }),
      ]);
    });

    it('sem motivo devolve 422 e não cancela', async () => {
      const booking = await create('2030-01-11T19:00:00-03:00');

      const response = await cancel(booking.id, {});

      expect(response.status).toBe(422);
      expect(response.body.error.details[0].field).toBe('reason');
      expect((await stored(booking.id)).status).toBe('confirmed');
    });

    it('reserva já cancelada devolve 409', async () => {
      const booking = await create('2030-01-11T19:00:00-03:00');
      await cancel(booking.id, { reason: 'Chuva forte' });

      const again = await cancel(booking.id, { reason: 'Chuva forte' });

      expect(again.status).toBe(409);
      expect(again.body.error.code).toBe('BOOKING_ALREADY_CANCELLED');
    });

    it('a reserva realocada e depois cancelada fica com o histórico completo, em ordem', async () => {
      const booking = await create('2030-01-11T19:00:00-03:00');
      await relocate(booking.id, {
        courtId: court2,
        startsAt: '2030-01-12T10:00:00-03:00',
        reason: 'Manutenção',
      });
      await cancel(booking.id, { reason: 'Cliente desistiu por telefone' });

      expect((await history(booking.id)).map((change) => change.action)).toEqual([
        'relocate',
        'cancel',
      ]);
    });
  });

  describe('acesso', () => {
    it('realocar e cancelar sem token devolvem 401 e não mudam nada', async () => {
      const booking = await create('2030-01-11T19:00:00-03:00');

      const relocateResponse = await relocate(
        booking.id,
        { courtId: court2, startsAt: '2030-01-12T10:00:00-03:00', reason: 'Manutenção' },
        false,
      );
      const cancelResponse = await cancel(booking.id, { reason: 'Chuva' }, false);

      expect(relocateResponse.status).toBe(401);
      expect(cancelResponse.status).toBe(401);
      const row = await stored(booking.id);
      expect(row.status).toBe('confirmed');
      expect(Number(row.court_id)).toBe(court1);
    });
  });
});
