import type { Queryable } from '../../db/pool.js';
import { ACCENTED_LETTERS, PLAIN_LETTERS, type ClientSearch } from '../../shared/search.js';

export type Rental = {
  id: number;
  startsAt: string;
  courtId: number;
  courtName: string;
  clientName: string;
  clientPhone: string;
  /** Valor por hora atual da quadra, em centavos; `null` quando a quadra não tem valor (D04). */
  valueCents: number | null;
};

export type RentalFilters = {
  from: string;
  to: string;
  courtId: number | null;
  client: ClientSearch | null;
};

type RentalDbRow = {
  id: string;
  starts_at: Date;
  court_id: string;
  court_name: string;
  customer_name: string;
  customer_phone: string;
  value_cents: number | null;
};

// RF10: só reservas confirmadas que já terminaram ($3 = agora). Canceladas e futuras ficam de fora.
// O nome é comparado sem acentos ($6, $7 = ACCENTED_LETTERS e PLAIN_LETTERS), o telefone pelos dígitos.
const LIST_RENTALS = `
  SELECT b.id, b.starts_at, b.court_id, c.name AS court_name, b.customer_name,
    b.customer_phone, round(c.hourly_price * 100)::int AS value_cents
  FROM bookings b
  JOIN courts c ON c.id = b.court_id
  WHERE b.status = 'confirmed'
    AND b.game_date BETWEEN $1::date AND $2::date
    AND b.ends_at <= $3::timestamptz
    AND ($4::bigint IS NULL OR b.court_id = $4::bigint)
    AND ($5::text IS NULL
      OR lower(translate(b.customer_name, $6::text, $7::text)) LIKE $5::text
      OR b.customer_phone LIKE $8::text)
  ORDER BY b.starts_at, c.name, b.id`;

export class ReportsRepository {
  constructor(private readonly db: Queryable) {}

  async listRentals(filters: RentalFilters, now: Date): Promise<Rental[]> {
    const { rows } = await this.db.query<RentalDbRow>(LIST_RENTALS, [
      filters.from,
      filters.to,
      now.toISOString(),
      filters.courtId,
      filters.client?.namePattern ?? null,
      ACCENTED_LETTERS,
      PLAIN_LETTERS,
      filters.client?.phonePattern ?? null,
    ]);
    return rows.map((row) => ({
      id: Number(row.id),
      startsAt: row.starts_at.toISOString(),
      courtId: Number(row.court_id),
      courtName: row.court_name,
      clientName: row.customer_name,
      clientPhone: row.customer_phone,
      valueCents: row.value_cents,
    }));
  }
}
