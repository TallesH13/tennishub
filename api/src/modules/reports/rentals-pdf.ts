import { APP_TIME_ZONE } from '../../db/pool.js';
import { A4, fitText, PdfDocument } from './pdf-document.js';
import type { RentalReport, RentalTotals } from './reports.service.js';

const MARGIN = 40;
const RIGHT = A4.width - MARGIN;
const TOP = A4.height - MARGIN;
const BOTTOM = 60;
const ROW_HEIGHT = 15;

// Colunas da tabela: posição x e largura disponível.
const COLUMNS = {
  date: { x: MARGIN, width: 95 },
  court: { x: 140, width: 95 },
  client: { x: 240, width: 165 },
  phone: { x: 410, width: 85 },
} as const;

const dateFormatter = new Intl.DateTimeFormat('pt-BR', {
  timeZone: 'UTC',
  day: '2-digit',
  month: '2-digit',
  year: 'numeric',
});

const dateTimeFormatter = new Intl.DateTimeFormat('pt-BR', {
  timeZone: APP_TIME_ZONE,
  day: '2-digit',
  month: '2-digit',
  year: 'numeric',
  hour: '2-digit',
  minute: '2-digit',
});

/** AAAA-MM-DD → DD/MM/AAAA. */
export function formatDate(isoDate: string): string {
  return dateFormatter.format(new Date(`${isoDate}T00:00:00Z`));
}

/** Data e hora no fuso de São Paulo: DD/MM/AAAA HH:MM. */
export function formatDateTime(iso: string): string {
  return dateTimeFormatter.format(new Date(iso)).replace(',', '');
}

export function formatMoney(cents: number): string {
  const [integer, decimals] = (cents / 100).toFixed(2).split('.') as [string, string];
  return `R$ ${integer.replace(/\B(?=(\d{3})+(?!\d))/g, '.')},${decimals}`;
}

/** D07: 31987654321 → (31) 98765-4321; 3133334444 → (31) 3333-4444. */
export function formatPhone(digits: string): string {
  const match = /^(\d{2})(\d{4,5})(\d{4})$/.exec(digits);
  return match ? `(${match[1]}) ${match[2]}-${match[3]}` : digits;
}

function plural(count: number, singular: string, pluralForm: string): string {
  return `${count} ${count === 1 ? singular : pluralForm}`;
}

function describeTotals(totals: RentalTotals): string {
  const value = totals.valueCents === null ? 'sem valor' : formatMoney(totals.valueCents);
  return `${plural(totals.count, 'locação', 'locações')} | ${plural(totals.hours, 'hora', 'horas')} | ${value}`;
}

/** RF10 / D12: cabeçalho com período e emissão, tabela das locações e totais. */
export function buildRentalReportPdf(report: RentalReport): Buffer {
  const pdf = new PdfDocument();
  let y = TOP;

  const newPage = () => {
    pdf.addPage();
    y = TOP;
  };

  const tableHeader = () => {
    const bold = { bold: true, size: 9 };
    pdf.text(COLUMNS.date.x, y, 'Data e hora', bold);
    pdf.text(COLUMNS.court.x, y, 'Quadra', bold);
    pdf.text(COLUMNS.client.x, y, 'Cliente', bold);
    pdf.text(COLUMNS.phone.x, y, 'Telefone', bold);
    pdf.textRight(RIGHT, y, 'Valor', bold);
    pdf.line(MARGIN, y - 4, RIGHT, y - 4);
    y -= ROW_HEIGHT + 2;
  };

  const ensureSpace = (height: number, repeatHeader = false) => {
    if (y - height >= BOTTOM) return;
    newPage();
    if (repeatHeader) tableHeader();
  };

  newPage();
  pdf.text(MARGIN, y, 'TennisHub - Relatório de locações', { bold: true, size: 16 });
  y -= 24;
  pdf.text(MARGIN, y, `Período: ${formatDate(report.from)} a ${formatDate(report.to)}`);
  y -= 14;
  pdf.text(MARGIN, y, `Emitido em: ${formatDateTime(report.generatedAt)}`);
  y -= 14;
  const filters = [
    report.courtName === null ? null : `quadra ${report.courtName}`,
    report.client === null ? null : `cliente "${report.client}"`,
  ].filter((filter) => filter !== null);
  if (filters.length > 0) {
    pdf.text(MARGIN, y, fitText(`Filtros: ${filters.join(', ')}`, RIGHT - MARGIN));
    y -= 14;
  }
  y -= 12;

  if (report.rentals.length === 0) {
    pdf.text(MARGIN, y, 'Nenhuma locação no período.');
    y -= ROW_HEIGHT * 2;
  } else {
    tableHeader();
    const cell = { size: 9 };
    for (const rental of report.rentals) {
      ensureSpace(ROW_HEIGHT, true);
      pdf.text(COLUMNS.date.x, y, formatDateTime(rental.startsAt), cell);
      pdf.text(COLUMNS.court.x, y, fitText(rental.courtName, COLUMNS.court.width, cell), cell);
      pdf.text(COLUMNS.client.x, y, fitText(rental.clientName, COLUMNS.client.width, cell), cell);
      pdf.text(COLUMNS.phone.x, y, formatPhone(rental.clientPhone), cell);
      pdf.textRight(
        RIGHT,
        y,
        rental.valueCents === null ? '-' : formatMoney(rental.valueCents),
        cell,
      );
      y -= ROW_HEIGHT;
    }
    y -= ROW_HEIGHT;
  }

  ensureSpace(ROW_HEIGHT * (report.byCourt.length + 4));
  pdf.text(MARGIN, y, 'Totais por quadra', { bold: true, size: 11 });
  y -= ROW_HEIGHT + 2;
  for (const court of report.byCourt) {
    ensureSpace(ROW_HEIGHT);
    pdf.text(MARGIN, y, fitText(court.courtName, 150));
    pdf.text(200, y, describeTotals(court));
    y -= ROW_HEIGHT;
  }
  y -= 4;
  pdf.line(MARGIN, y + 10, RIGHT, y + 10);
  pdf.text(MARGIN, y - 4, 'Total geral', { bold: true });
  pdf.text(200, y - 4, describeTotals(report.totals), { bold: true });

  for (let page = 0; page < pdf.pageCount; page++) {
    pdf.text(RIGHT - 70, 30, `Página ${page + 1} de ${pdf.pageCount}`, { size: 8 }, page);
  }

  return pdf.toBuffer();
}
