import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { isoDateSchema, isValidIsoDateTime, optionalQueryParam } from '../../shared/dates.js';
import type { BookingsService } from './bookings.service.js';

const HOUR_MS = 60 * 60 * 1000;

// Nome e sobrenome: ao menos duas palavras com letras (acentos, apóstrofo e hífen valem).
const FULL_NAME = /^\p{L}[\p{L}'.-]*(\s+\p{L}[\p{L}'.-]*)+$/u;

// D07: DDD sem zero + 8 dígitos (fixo, começando de 2 a 5) ou 9 dígitos (celular, começando com 9).
const BRAZILIAN_PHONE = /^[1-9][1-9](?:[2-5]\d{7}|9\d{8})$/;

const courtIdField = z.coerce
  .number({ error: 'Informe a quadra.' })
  .int('Quadra inválida.')
  .positive('Quadra inválida.');

const startsAtField = z
  .string({ error: 'Informe o horário da reserva.' })
  .refine(isValidIsoDateTime, {
    message: 'Horário deve estar no formato ISO-8601 com fuso horário.',
    abort: true,
  })
  // O fuso de São Paulo é UTC-3, então a hora cheia local também é hora cheia em UTC.
  .refine((value) => Date.parse(value) % HOUR_MS === 0, 'A reserva deve começar em hora cheia.');

export const createBookingBodySchema = z.object({
  courtId: courtIdField,
  startsAt: startsAtField,
  customerName: z
    .string({ error: 'Informe o nome completo.' })
    .transform((value) => value.trim().replace(/\s+/g, ' '))
    .pipe(
      z
        .string()
        .min(5, { message: 'O nome deve ter entre 5 e 100 caracteres.', abort: true })
        .max(100, { message: 'O nome deve ter entre 5 e 100 caracteres.', abort: true })
        .regex(FULL_NAME, 'Informe nome e sobrenome.'),
    ),
  customerPhone: z
    .string({ error: 'Informe o telefone.' })
    .transform((value) => value.replace(/\D/g, ''))
    .pipe(z.string().regex(BRAZILIAN_PHONE, 'Telefone inválido. Informe DDD e número.')),
});

// O telefone pode vir com máscara: o serviço compara só os dígitos (D07).
export const bookingIdentitySchema = z.object({
  code: z
    .string({ error: 'Informe o código da reserva.' })
    .trim()
    .min(1, 'Informe o código da reserva.'),
  phone: z.string({ error: 'Informe o telefone.' }).trim().min(1, 'Informe o telefone.'),
});

export const rescheduleBookingBodySchema = bookingIdentitySchema.extend({
  courtId: courtIdField,
  startsAt: startsAtField,
});

export function publicBookingsRoutes(service: BookingsService) {
  return async function register(app: FastifyInstance): Promise<void> {
    app.post('/bookings', async (request, reply) => {
      const input = createBookingBodySchema.parse(request.body ?? {});
      const booking = await service.createBooking(input);
      return reply.status(201).send({ booking });
    });

    app.post('/bookings/lookup', async (request) => {
      const identity = bookingIdentitySchema.parse(request.body ?? {});
      return { booking: await service.findBooking({ ...identity, ip: request.ip }) };
    });

    app.post('/bookings/cancel', async (request) => {
      const identity = bookingIdentitySchema.parse(request.body ?? {});
      return { booking: await service.cancelBooking({ ...identity, ip: request.ip }) };
    });

    app.post('/bookings/reschedule', async (request) => {
      const input = rescheduleBookingBodySchema.parse(request.body ?? {});
      return { booking: await service.rescheduleBooking({ ...input, ip: request.ip }) };
    });
  };
}

const reasonField = z
  .string({ error: 'Informe o motivo.' })
  .trim()
  .min(3, { message: 'Informe o motivo (pelo menos 3 caracteres).', abort: true })
  .max(500, 'O motivo deve ter no máximo 500 caracteres.');

const bookingIdParamsSchema = z.object({
  id: z.coerce.number().int('Reserva inválida.').positive('Reserva inválida.'),
});

export const ownerRelocateBodySchema = z.object({
  courtId: courtIdField,
  startsAt: startsAtField,
  reason: reasonField,
});

export const ownerCancelBodySchema = z.object({ reason: reasonField });

const MAX_PAGE_SIZE = 100;
export const DEFAULT_PAGE_SIZE = 50;

// RF08: `date` busca um dia só (usado pelo app); `from`/`to` buscam um período.
export const ownerBookingsQuerySchema = z
  .object({
    date: optionalQueryParam(isoDateSchema),
    from: optionalQueryParam(isoDateSchema),
    to: optionalQueryParam(isoDateSchema),
    courtId: optionalQueryParam(courtIdField),
    status: optionalQueryParam(
      z.enum(['confirmed', 'cancelled'], { error: 'Use confirmed ou cancelled.' }),
    ),
    client: optionalQueryParam(
      z.string().trim().max(100, 'A busca deve ter no máximo 100 caracteres.'),
    ),
    page: optionalQueryParam(z.coerce.number().int('Página inválida.').min(1, 'Página inválida.')),
    pageSize: optionalQueryParam(
      z.coerce
        .number()
        .int('Tamanho de página inválido.')
        .min(1, 'Tamanho de página inválido.')
        .max(MAX_PAGE_SIZE, `Use no máximo ${MAX_PAGE_SIZE} itens por página.`),
    ),
  })
  .superRefine((query, ctx) => {
    if (query.date !== undefined && (query.from !== undefined || query.to !== undefined)) {
      ctx.addIssue({
        code: 'custom',
        path: ['date'],
        message: 'Use a data ou o período (from e to), não os dois.',
      });
    }
    if (query.from !== undefined && query.to !== undefined && query.to < query.from) {
      ctx.addIssue({
        code: 'custom',
        path: ['to'],
        message: 'A data final deve ser igual ou posterior à inicial.',
      });
    }
  })
  .transform((query) => ({
    from: query.date ?? query.from ?? null,
    to: query.date ?? query.to ?? null,
    courtId: query.courtId ?? null,
    status: query.status ?? null,
    client: query.client || null,
    page: query.page ?? 1,
    pageSize: query.pageSize ?? DEFAULT_PAGE_SIZE,
  }));

// Montadas dentro de /api/owner, que já exige a sessão do proprietário.
export function ownerBookingsRoutes(service: BookingsService) {
  return async function register(app: FastifyInstance): Promise<void> {
    app.get('/bookings', async (request) => {
      const query = ownerBookingsQuerySchema.parse(request.query ?? {});
      return service.listForOwner(query);
    });

    app.post('/bookings/:id/relocate', async (request) => {
      const { id } = bookingIdParamsSchema.parse(request.params);
      const input = ownerRelocateBodySchema.parse(request.body ?? {});
      return { booking: await service.relocateByOwner(id, input) };
    });

    app.post('/bookings/:id/cancel', async (request) => {
      const { id } = bookingIdParamsSchema.parse(request.params);
      const { reason } = ownerCancelBodySchema.parse(request.body ?? {});
      return { booking: await service.cancelByOwner(id, reason) };
    });
  };
}
