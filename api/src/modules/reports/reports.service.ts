import type pg from 'pg';
import { NotFoundError } from '../../shared/errors.js';
import { clientSearch } from '../../shared/search.js';
import type { CourtsRepository } from '../courts/courts.repository.js';
import { ReportsRepository, type Rental } from './reports.repository.js';

export type RentalReportQuery = {
  from: string;
  to: string;
  courtId: number | null;
  /** Parte do nome ou do telefone do cliente. */
  client: string | null;
};

export type RentalTotals = {
  count: number;
  /** Toda reserva tem exatamente 1 hora (RF02). */
  hours: number;
  /** Soma dos valores conhecidos; `null` quando nenhuma locação tem valor (D04). */
  valueCents: number | null;
};

export type CourtTotals = RentalTotals & { courtId: number; courtName: string };

export type RentalReport = {
  from: string;
  to: string;
  courtId: number | null;
  courtName: string | null;
  client: string | null;
  generatedAt: string;
  rentals: Rental[];
  totals: RentalTotals;
  /** Só as quadras com locação no período, em ordem alfabética. */
  byCourt: CourtTotals[];
};

export function sumRentals(rentals: Rental[]): RentalTotals {
  let valueCents: number | null = null;
  for (const rental of rentals) {
    if (rental.valueCents !== null) valueCents = (valueCents ?? 0) + rental.valueCents;
  }
  return { count: rentals.length, hours: rentals.length, valueCents };
}

export function totalsByCourt(rentals: Rental[]): CourtTotals[] {
  const groups = new Map<number, Rental[]>();
  for (const rental of rentals) {
    groups.set(rental.courtId, [...(groups.get(rental.courtId) ?? []), rental]);
  }
  return [...groups.values()]
    .map((group) => ({
      courtId: group[0]!.courtId,
      courtName: group[0]!.courtName,
      ...sumRentals(group),
    }))
    .sort((a, b) => a.courtName.localeCompare(b.courtName, 'pt-BR'));
}

/** RF10: locações realizadas no período, com totais gerais e por quadra. */
export class ReportsService {
  private readonly repository: ReportsRepository;

  constructor(
    pool: pg.Pool,
    private readonly courtsRepository: CourtsRepository,
    private readonly now: () => number = () => Date.now(),
  ) {
    this.repository = new ReportsRepository(pool);
  }

  async rentalReport(query: RentalReportQuery): Promise<RentalReport> {
    const court =
      query.courtId === null ? null : await this.courtsRepository.findById(query.courtId);
    if (query.courtId !== null && court === null) {
      throw new NotFoundError('Quadra não encontrada.');
    }

    const generatedAt = new Date(this.now());
    const rentals = await this.repository.listRentals(
      {
        from: query.from,
        to: query.to,
        courtId: query.courtId,
        client: query.client === null ? null : clientSearch(query.client),
      },
      generatedAt,
    );

    return {
      from: query.from,
      to: query.to,
      courtId: query.courtId,
      courtName: court?.name ?? null,
      client: query.client,
      generatedAt: generatedAt.toISOString(),
      rentals,
      totals: sumRentals(rentals),
      byCourt: totalsByCourt(rentals),
    };
  }
}
