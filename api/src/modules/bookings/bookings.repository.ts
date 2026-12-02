import type { Queryable } from '../../db/pool.js';
import { ACCENTED_LETTERS, PLAIN_LETTERS, type ClientSearch } from '../../shared/search.js';

export type BookingStatus = 'confirmed' | 'cancelled';

export type Booking = {
  id: number;
  code: string;
  courtId: number;
  courtName: string;
  startsAt: string;
  endsAt: string;
  customerName: string;
  customerPhone: string;
  status: BookingStatus;
  needsRelocation: boolean;
  relocationReason: string | null;
  cancelledBy: 'customer' | 'owner' | null;
  cancellationReason: string | null;
  createdAt: string;
};

export type NewBooking = {
  courtId: number;
  startsAt: string;
  customerName: string;
  customerPhone: string;
  code: string;
};

type BookingDbRow = {
  id: string;
  code: string;
  court_id: string;
  court_name: string;
  starts_at: Date;
  ends_at: Date;
  customer_name: string;
  customer_phone: string;
  status: BookingStatus;
  needs_relocation: boolean;
  relocation_reason: string | null;
  cancelled_by: 'customer' | 'owner' | null;
  cancellation_reason: string | null;
  created_at: Date;
};

export const BOOKING_COLUMNS = `b.id, b.code, b.court_id, c.name AS court_name, b.starts_at, b.ends_at,
  b.customer_name, b.customer_phone, b.status, b.needs_relocation, b.relocation_reason,
  b.cancelled_by, b.cancellation_reason, b.created_at`;

// SQL fixo, sem interpolação: código e telefone vão sempre como parâmetros ($1, $2).
const FIND_BY_CODE_AND_PHONE = `
  SELECT b.id, b.code, b.court_id, c.name AS court_name, b.starts_at, b.ends_at,
    b.customer_name, b.customer_phone, b.status, b.needs_relocation, b.relocation_reason,
    b.cancelled_by, b.cancellation_reason, b.created_at
  FROM bookings b
  JOIN courts c ON c.id = b.court_id
  WHERE b.code = $1 AND b.customer_phone = $2`;

// Trava a linha da reserva até o fim da transação, para cancelar ou remarcar com segurança.
const FIND_BY_CODE_AND_PHONE_FOR_UPDATE = `
  SELECT b.id, b.code, b.court_id, c.name AS court_name, b.starts_at, b.ends_at,
    b.customer_name, b.customer_phone, b.status, b.needs_relocation, b.relocation_reason,
    b.cancelled_by, b.cancellation_reason, b.created_at
  FROM bookings b
  JOIN courts c ON c.id = b.court_id
  WHERE b.code = $1 AND b.customer_phone = $2
  FOR UPDATE OF b`;

const FIND_BY_ID = `
  SELECT b.id, b.code, b.court_id, c.name AS court_name, b.starts_at, b.ends_at,
    b.customer_name, b.customer_phone, b.status, b.needs_relocation, b.relocation_reason,
    b.cancelled_by, b.cancellation_reason, b.created_at
  FROM bookings b
  JOIN courts c ON c.id = b.court_id
  WHERE b.id = $1`;

const FIND_BY_ID_FOR_UPDATE = `
  SELECT b.id, b.code, b.court_id, c.name AS court_name, b.starts_at, b.ends_at,
    b.customer_name, b.customer_phone, b.status, b.needs_relocation, b.relocation_reason,
    b.cancelled_by, b.cancellation_reason, b.created_at
  FROM bookings b
  JOIN courts c ON c.id = b.court_id
  WHERE b.id = $1
  FOR UPDATE OF b`;

export type OwnerBookingFilters = {
  /** Primeiro dia (AAAA-MM-DD, fuso de São Paulo). `null` não limita. */
  from: string | null;
  /** Último dia, incluído. `null` não limita. */
  to: string | null;
  courtId: number | null;
  status: BookingStatus | null;
  client: ClientSearch | null;
};

// Filtros opcionais como parâmetros: `NULL` desliga o filtro. O nome é comparado sem
// acentos ($6, $7 = tabelas de ACCENTED_LETTERS e PLAIN_LETTERS) e o telefone só pelos dígitos.
// O LEFT JOIN garante uma linha com o total mesmo quando a página pedida está vazia.
const LIST_FOR_OWNER = `
  WITH filtered AS (
    SELECT b.id, b.code, b.court_id, c.name AS court_name, b.starts_at, b.ends_at,
      b.customer_name, b.customer_phone, b.status, b.needs_relocation, b.relocation_reason,
      b.cancelled_by, b.cancellation_reason, b.created_at
    FROM bookings b
    JOIN courts c ON c.id = b.court_id
    WHERE ($1::date IS NULL OR b.game_date >= $1::date)
      AND ($2::date IS NULL OR b.game_date <= $2::date)
      AND ($3::bigint IS NULL OR b.court_id = $3::bigint)
      AND ($4::text IS NULL OR b.status = $4::text)
      AND ($5::text IS NULL
        OR lower(translate(b.customer_name, $6::text, $7::text)) LIKE $5::text
        OR b.customer_phone LIKE $8::text)
  ),
  page AS (
    SELECT * FROM filtered
    ORDER BY starts_at, court_id, id
    LIMIT $9 OFFSET $10
  )
  SELECT t.total, p.*
  FROM (SELECT count(*) AS total FROM filtered) t
  LEFT JOIN page p ON true
  ORDER BY p.starts_at, p.court_id, p.id`;

export type BookingChange = {
  action: 'relocate' | 'cancel';
  changedBy: 'owner' | 'customer';
  previousCourtId: number;
  previousStartsAt: string;
  newCourtId: number | null;
  newStartsAt: string | null;
  reason: string | null;
  createdAt: string;
};

export function mapBookingRow(row: BookingDbRow): Booking {
  return {
    id: Number(row.id),
    code: row.code,
    courtId: Number(row.court_id),
    courtName: row.court_name,
    startsAt: row.starts_at.toISOString(),
    endsAt: row.ends_at.toISOString(),
    customerName: row.customer_name,
    customerPhone: row.customer_phone,
    status: row.status,
    needsRelocation: row.needs_relocation,
    relocationReason: row.relocation_reason,
    cancelledBy: row.cancelled_by,
    cancellationReason: row.cancellation_reason,
    createdAt: row.created_at.toISOString(),
  };
}

export class BookingsRepository {
  constructor(private readonly db: Queryable) {}

  /**
   * Trava, até o fim da transação, quem tenta reservar a mesma quadra e horário (D16).
   * Só funciona com `db` sendo o client de uma transação.
   */
  async lockSlot(courtId: number, startsAt: string): Promise<void> {
    await this.db.query('SELECT pg_advisory_xact_lock(hashtextextended($1, 0))', [
      `booking-slot:${courtId}:${new Date(startsAt).toISOString()}`,
    ]);
  }

  /** Trava, até o fim da transação, quem tenta reservar com o mesmo telefone no mesmo dia (RF03). */
  async lockCustomerDay(customerPhone: string, gameDate: string): Promise<void> {
    await this.db.query('SELECT pg_advisory_xact_lock(hashtextextended($1, 0))', [
      `booking-customer-day:${customerPhone}:${gameDate}`,
    ]);
  }

  /** `exceptBookingId` deixa a própria reserva fora da conta ao remarcar dentro do mesmo dia. */
  async countConfirmedOnGameDate(
    customerPhone: string,
    gameDate: string,
    exceptBookingId: number | null = null,
  ): Promise<number> {
    const { rows } = await this.db.query<{ total: string }>(
      `SELECT count(*) AS total
       FROM bookings
       WHERE customer_phone = $1 AND game_date = $2::date AND status = 'confirmed'
         AND ($3::bigint IS NULL OR id <> $3::bigint)`,
      [customerPhone, gameDate, exceptBookingId],
    );
    return Number(rows[0]?.total ?? 0);
  }

  /** Agendamentos vistos pelo proprietário (RF08), em ordem de data e hora. */
  async listForOwner(
    filters: OwnerBookingFilters,
    page: { limit: number; offset: number },
  ): Promise<{ bookings: Booking[]; total: number }> {
    // Página vazia: a única linha traz o total e as colunas da reserva nulas.
    const { rows } = await this.db.query<{ total: string } & (BookingDbRow | { id: null })>(
      LIST_FOR_OWNER,
      [
        filters.from,
        filters.to,
        filters.courtId,
        filters.status,
        filters.client?.namePattern ?? null,
        ACCENTED_LETTERS,
        PLAIN_LETTERS,
        filters.client?.phonePattern ?? null,
        page.limit,
        page.offset,
      ],
    );
    return {
      total: Number(rows[0]?.total ?? 0),
      bookings: rows
        .filter((row): row is { total: string } & BookingDbRow => row.id !== null)
        .map(mapBookingRow),
    };
  }

  async findByCodeAndPhone(
    code: string,
    customerPhone: string,
    options: { forUpdate?: boolean } = {},
  ): Promise<Booking | null> {
    const sql = options.forUpdate ? FIND_BY_CODE_AND_PHONE_FOR_UPDATE : FIND_BY_CODE_AND_PHONE;
    const { rows } = await this.db.query<BookingDbRow>(sql, [code, customerPhone]);
    return rows[0] ? mapBookingRow(rows[0]) : null;
  }

  async cancelByCustomer(bookingId: number): Promise<Booking> {
    const { rows } = await this.db.query<BookingDbRow>(
      `WITH updated AS (
         UPDATE bookings
         SET status = 'cancelled', cancelled_at = now(), cancelled_by = 'customer'
         WHERE id = $1
         RETURNING *
       )
       SELECT ${BOOKING_COLUMNS} FROM updated b JOIN courts c ON c.id = b.court_id`,
      [bookingId],
    );
    return mapBookingRow(rows[0]!);
  }

  /** Muda quadra e horário mantendo o código; a reserva deixa de precisar de realocação. */
  async moveTo(bookingId: number, courtId: number, startsAt: string): Promise<Booking> {
    const { rows } = await this.db.query<BookingDbRow>(
      `WITH updated AS (
         UPDATE bookings
         SET court_id = $2, starts_at = $3::timestamptz,
             ends_at = $3::timestamptz + interval '1 hour', needs_relocation = false
         WHERE id = $1
         RETURNING *
       )
       SELECT ${BOOKING_COLUMNS} FROM updated b JOIN courts c ON c.id = b.court_id`,
      [bookingId, courtId, startsAt],
    );
    return mapBookingRow(rows[0]!);
  }

  async findById(
    bookingId: number,
    options: { forUpdate?: boolean } = {},
  ): Promise<Booking | null> {
    const sql = options.forUpdate ? FIND_BY_ID_FOR_UPDATE : FIND_BY_ID;
    const { rows } = await this.db.query<BookingDbRow>(sql, [bookingId]);
    return rows[0] ? mapBookingRow(rows[0]) : null;
  }

  async relocateByOwner(
    bookingId: number,
    courtId: number,
    startsAt: string,
    reason: string,
  ): Promise<Booking> {
    const { rows } = await this.db.query<BookingDbRow>(
      `WITH updated AS (
         UPDATE bookings
         SET court_id = $2, starts_at = $3::timestamptz,
             ends_at = $3::timestamptz + interval '1 hour',
             relocation_reason = $4, needs_relocation = false
         WHERE id = $1
         RETURNING *
       )
       SELECT ${BOOKING_COLUMNS} FROM updated b JOIN courts c ON c.id = b.court_id`,
      [bookingId, courtId, startsAt, reason],
    );
    return mapBookingRow(rows[0]!);
  }

  async cancelByOwner(bookingId: number, reason: string): Promise<Booking> {
    const { rows } = await this.db.query<BookingDbRow>(
      `WITH updated AS (
         UPDATE bookings
         SET status = 'cancelled', cancelled_at = now(), cancelled_by = 'owner',
             cancellation_reason = $2
         WHERE id = $1
         RETURNING *
       )
       SELECT ${BOOKING_COLUMNS} FROM updated b JOIN courts c ON c.id = b.court_id`,
      [bookingId, reason],
    );
    return mapBookingRow(rows[0]!);
  }

  async recordChange(bookingId: number, change: Omit<BookingChange, 'createdAt'>): Promise<void> {
    await this.db.query(
      `INSERT INTO booking_changes
         (booking_id, action, changed_by, previous_court_id, previous_starts_at,
          new_court_id, new_starts_at, reason)
       VALUES ($1, $2, $3, $4, $5::timestamptz, $6, $7::timestamptz, $8)`,
      [
        bookingId,
        change.action,
        change.changedBy,
        change.previousCourtId,
        change.previousStartsAt,
        change.newCourtId,
        change.newStartsAt,
        change.reason,
      ],
    );
  }

  async listChanges(bookingId: number): Promise<BookingChange[]> {
    const { rows } = await this.db.query<{
      action: 'relocate' | 'cancel';
      changed_by: 'owner' | 'customer';
      previous_court_id: string;
      previous_starts_at: Date;
      new_court_id: string | null;
      new_starts_at: Date | null;
      reason: string | null;
      created_at: Date;
    }>(
      `SELECT action, changed_by, previous_court_id, previous_starts_at, new_court_id,
              new_starts_at, reason, created_at
       FROM booking_changes
       WHERE booking_id = $1
       ORDER BY created_at ASC, id ASC`,
      [bookingId],
    );
    return rows.map((row) => ({
      action: row.action,
      changedBy: row.changed_by,
      previousCourtId: Number(row.previous_court_id),
      previousStartsAt: row.previous_starts_at.toISOString(),
      newCourtId: row.new_court_id === null ? null : Number(row.new_court_id),
      newStartsAt: row.new_starts_at?.toISOString() ?? null,
      reason: row.reason,
      createdAt: row.created_at.toISOString(),
    }));
  }

  /** Devolve `null` quando o código já existe, para o serviço tentar outro. */
  async insert(data: NewBooking): Promise<Booking | null> {
    const { rows } = await this.db.query<BookingDbRow>(
      `WITH inserted AS (
         INSERT INTO bookings (court_id, starts_at, ends_at, customer_name, customer_phone, code)
         VALUES ($1, $2::timestamptz, $2::timestamptz + interval '1 hour', $3, $4, $5)
         ON CONFLICT ON CONSTRAINT bookings_code_key DO NOTHING
         RETURNING *
       )
       SELECT ${BOOKING_COLUMNS}
       FROM inserted b
       JOIN courts c ON c.id = b.court_id`,
      [data.courtId, data.startsAt, data.customerName, data.customerPhone, data.code],
    );
    return rows[0] ? mapBookingRow(rows[0]) : null;
  }
}
