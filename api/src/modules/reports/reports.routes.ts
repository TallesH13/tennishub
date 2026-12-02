import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { addYearsToIsoDate, isoDateSchema, optionalQueryParam } from '../../shared/dates.js';
import { buildRentalReportPdf } from './rentals-pdf.js';
import type { RentalReportQuery, ReportsService } from './reports.service.js';

// RF10: período obrigatório (até 1 ano); quadra e cliente opcionais.
export const rentalReportQuerySchema = z
  .object({
    from: isoDateSchema,
    to: isoDateSchema,
    courtId: optionalQueryParam(
      z.coerce.number().int('Quadra inválida.').positive('Quadra inválida.'),
    ),
    client: optionalQueryParam(
      z.string().trim().max(100, 'A busca deve ter no máximo 100 caracteres.'),
    ),
  })
  .superRefine((query, ctx) => {
    if (query.to < query.from) {
      ctx.addIssue({
        code: 'custom',
        path: ['to'],
        message: 'A data final deve ser igual ou posterior à inicial.',
      });
    } else if (query.to > addYearsToIsoDate(query.from, 1)) {
      ctx.addIssue({
        code: 'custom',
        path: ['to'],
        message: 'O período deve ter no máximo 1 ano.',
      });
    }
  })
  .transform((query): RentalReportQuery => ({
    from: query.from,
    to: query.to,
    courtId: query.courtId ?? null,
    client: query.client || null,
  }));

// Montadas dentro de /api/owner: o relatório traz nome e telefone dos clientes (RNF07).
export function ownerReportsRoutes(service: ReportsService) {
  return async function register(app: FastifyInstance): Promise<void> {
    app.get('/reports/rentals', async (request, reply) => {
      const report = await service.rentalReport(rentalReportQuerySchema.parse(request.query ?? {}));
      return reply.header('Cache-Control', 'no-store').send(report);
    });

    app.get('/reports/rentals.pdf', async (request, reply) => {
      const report = await service.rentalReport(rentalReportQuerySchema.parse(request.query ?? {}));
      return reply
        .type('application/pdf')
        .header(
          'Content-Disposition',
          `attachment; filename="relatorio-locacoes-${report.from}-a-${report.to}.pdf"`,
        )
        .header('Cache-Control', 'no-store')
        .send(buildRentalReportPdf(report));
    });
  };
}
