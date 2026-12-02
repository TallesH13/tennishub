import { describe, expect, it } from 'vitest';
import { fitText, PdfDocument } from '../../src/modules/reports/pdf-document.js';
import type { Rental } from '../../src/modules/reports/reports.repository.js';
import {
  formatDateTime,
  formatMoney,
  formatPhone,
  buildRentalReportPdf,
} from '../../src/modules/reports/rentals-pdf.js';
import {
  sumRentals,
  totalsByCourt,
  type RentalReport,
} from '../../src/modules/reports/reports.service.js';

function rental(overrides: Partial<Rental> = {}): Rental {
  return {
    id: 1,
    startsAt: '2030-01-05T13:00:00.000Z',
    courtId: 1,
    courtName: 'Quadra 1',
    clientName: 'Ana Souza',
    clientPhone: '31999990000',
    valueCents: 8000,
    ...overrides,
  };
}

function report(rentals: Rental[]): RentalReport {
  return {
    from: '2030-01-01',
    to: '2030-01-31',
    courtId: null,
    courtName: null,
    client: null,
    generatedAt: '2030-01-10T15:30:00.000Z',
    rentals,
    totals: sumRentals(rentals),
    byCourt: totalsByCourt(rentals),
  };
}

/** Confere se cada entrada do xref aponta para o início do objeto certo. */
function expectValidXref(pdf: Buffer): void {
  const text = pdf.toString('latin1');
  const startxref = Number(/startxref\n(\d+)\n%%EOF\n$/.exec(text)![1]);
  expect(text.slice(startxref, startxref + 4)).toBe('xref');
  const entries = [...text.slice(startxref).matchAll(/^(\d{10}) 00000 n $/gm)];
  expect(entries.length).toBeGreaterThan(3);
  entries.forEach((entry, index) => {
    expect(text.startsWith(`${index + 1} 0 obj\n`, Number(entry[1]))).toBe(true);
  });
}

describe('Relatório de locações (unidade)', () => {
  it('soma os totais e deixa o valor nulo quando nenhuma locação tem valor', () => {
    expect(
      sumRentals([rental(), rental({ valueCents: null }), rental({ valueCents: 9050 })]),
    ).toEqual({
      count: 3,
      hours: 3,
      valueCents: 17050,
    });
    expect(sumRentals([rental({ valueCents: null })]).valueCents).toBeNull();
    expect(sumRentals([])).toEqual({ count: 0, hours: 0, valueCents: null });
  });

  it('agrupa os totais por quadra em ordem alfabética', () => {
    const totals = totalsByCourt([
      rental({ courtId: 2, courtName: 'Quadra B' }),
      rental({ courtId: 1, courtName: 'Quadra A', valueCents: null }),
      rental({ courtId: 2, courtName: 'Quadra B' }),
    ]);

    expect(totals).toEqual([
      { courtId: 1, courtName: 'Quadra A', count: 1, hours: 1, valueCents: null },
      { courtId: 2, courtName: 'Quadra B', count: 2, hours: 2, valueCents: 16000 },
    ]);
  });

  it('formata data e hora em São Paulo, valor em reais e telefone', () => {
    expect(formatDateTime('2030-01-06T22:00:00.000Z')).toBe('06/01/2030 19:00');
    expect(formatMoney(123456789)).toBe('R$ 1.234.567,89');
    expect(formatMoney(5)).toBe('R$ 0,05');
    expect(formatPhone('31987654321')).toBe('(31) 98765-4321');
    expect(formatPhone('3133334444')).toBe('(31) 3333-4444');
  });

  it('corta o texto que não cabe na coluna', () => {
    expect(fitText('Curto', 100)).toBe('Curto');
    const cut = fitText('Maria Aparecida dos Santos Albuquerque Figueiredo', 100, { size: 9 });
    expect(cut.endsWith('...')).toBe(true);
    expect(cut.length).toBeLessThan(30);
  });

  it('gera PDF válido, com acentos em WinAnsi e xref correto', () => {
    const pdf = buildRentalReportPdf(report([rental({ clientName: 'João Araújo' })]));

    expectValidXref(pdf);
    // "ã" e "ú" ocupam um byte cada (WinAnsi), não dois (UTF-8).
    expect(pdf.includes(Buffer.from('João Araújo', 'latin1'))).toBe(true);
    expect(pdf.includes(Buffer.from('João', 'utf8'))).toBe(false);
  });

  it('quebra em várias páginas, repete o cabeçalho da tabela e numera as páginas', () => {
    const rentals = Array.from({ length: 120 }, (_, index) =>
      rental({ id: index + 1, clientName: `Cliente Número ${index + 1}` }),
    );
    const text = buildRentalReportPdf(report(rentals)).toString('latin1');

    const pages = Number(/\/Count (\d+)/.exec(text)![1]);
    expect(pages).toBeGreaterThan(1);
    expect(text).toContain(`Página ${pages} de ${pages}`);
    expect(text.match(/\(Data e hora\)/g)!.length).toBeGreaterThan(1);
    expect(text).toContain('Cliente Número 120');
    expect(text).toContain('120 locações | 120 horas | R$ 9.600,00');
  });

  it('troca caracteres fora da WinAnsi por "?" e escapa parênteses e barras', () => {
    const pdf = new PdfDocument();
    pdf.text(10, 10, 'Ok (sim) \\ 😀 ✓');

    expect(pdf.toBuffer().toString('latin1')).toContain('(Ok \\(sim\\) \\\\ ? ?) Tj');
  });
});
