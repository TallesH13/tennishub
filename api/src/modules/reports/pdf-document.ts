/**
 * Gerador mínimo de PDF (sem dependências): páginas A4 com texto em Helvetica e linhas.
 *
 * O texto usa a codificação WinAnsi, que cobre os acentos do português; caracteres fora
 * dela viram "?". Os streams vão sem compressão, então o texto fica legível no arquivo.
 */

export const A4 = { width: 595, height: 842 } as const;

export type TextOptions = { size?: number; bold?: boolean };

// Largura média de um caractere em Helvetica, em fração do tamanho da fonte.
const AVERAGE_CHAR_WIDTH = { regular: 0.5, bold: 0.55 } as const;

function toWinAnsi(value: string): string {
  let result = '';
  for (const char of value.normalize('NFC')) {
    const code = char.codePointAt(0)!;
    result += (code >= 0x20 && code < 0x7f) || (code >= 0xa0 && code <= 0xff) ? char : '?';
  }
  return result;
}

function escapePdfText(value: string): string {
  return toWinAnsi(value).replace(/[\\()]/g, (char) => `\\${char}`);
}

function formatNumber(value: number): string {
  return Number(value.toFixed(2)).toString();
}

/** Largura aproximada do texto, para alinhar à direita e cortar o que não cabe. */
export function estimateTextWidth(text: string, options: TextOptions = {}): number {
  const size = options.size ?? 10;
  return text.length * size * AVERAGE_CHAR_WIDTH[options.bold ? 'bold' : 'regular'];
}

/** Corta o texto com "..." para caber em `maxWidth`. */
export function fitText(text: string, maxWidth: number, options: TextOptions = {}): string {
  if (estimateTextWidth(text, options) <= maxWidth) return text;
  let cut = text;
  while (cut.length > 0 && estimateTextWidth(`${cut}...`, options) > maxWidth) {
    cut = cut.slice(0, -1);
  }
  return `${cut.trimEnd()}...`;
}

export class PdfDocument {
  private readonly pages: string[][] = [];

  get pageCount(): number {
    return this.pages.length;
  }

  addPage(): void {
    this.pages.push([]);
  }

  /** Escreve na página `page` (a atual, por padrão). `y` conta de baixo para cima. */
  text(x: number, y: number, value: string, options: TextOptions = {}, page?: number): void {
    const font = options.bold ? 'F2' : 'F1';
    this.page(page).push(
      `BT /${font} ${options.size ?? 10} Tf ${formatNumber(x)} ${formatNumber(y)} Td (${escapePdfText(value)}) Tj ET`,
    );
  }

  textRight(right: number, y: number, value: string, options: TextOptions = {}): void {
    this.text(right - estimateTextWidth(value, options), y, value, options);
  }

  line(x1: number, y1: number, x2: number, y2: number, width = 0.5): void {
    this.page().push(
      `${formatNumber(width)} w ${formatNumber(x1)} ${formatNumber(y1)} m ${formatNumber(x2)} ${formatNumber(y2)} l S`,
    );
  }

  toBuffer(): Buffer {
    if (this.pages.length === 0) this.addPage();

    const pageIds = this.pages.map((_, index) => 5 + index * 2);
    const objects = new Map<number, string>([
      [1, '<< /Type /Catalog /Pages 2 0 R >>'],
      [
        2,
        `<< /Type /Pages /Kids [${pageIds.map((id) => `${id} 0 R`).join(' ')}] /Count ${pageIds.length} >>`,
      ],
      [3, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>'],
      [4, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>'],
    ]);
    this.pages.forEach((operations, index) => {
      const pageId = pageIds[index]!;
      const content = operations.join('\n');
      objects.set(
        pageId,
        `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${A4.width} ${A4.height}] ` +
          `/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents ${pageId + 1} 0 R >>`,
      );
      objects.set(
        pageId + 1,
        `<< /Length ${Buffer.byteLength(content, 'latin1')} >>\nstream\n${content}\nendstream`,
      );
    });

    // Tudo em latin1: um caractere, um byte, então os deslocamentos do xref batem.
    const chunks: string[] = ['%PDF-1.4\n'];
    const offsets: number[] = [];
    let length = Buffer.byteLength(chunks[0]!, 'latin1');
    const count = objects.size;
    for (let id = 1; id <= count; id++) {
      const chunk = `${id} 0 obj\n${objects.get(id)}\nendobj\n`;
      offsets.push(length);
      chunks.push(chunk);
      length += Buffer.byteLength(chunk, 'latin1');
    }

    chunks.push(
      `xref\n0 ${count + 1}\n0000000000 65535 f \n`,
      ...offsets.map((offset) => `${String(offset).padStart(10, '0')} 00000 n \n`),
      `trailer\n<< /Size ${count + 1} /Root 1 0 R >>\nstartxref\n${length}\n%%EOF\n`,
    );
    return Buffer.from(chunks.join(''), 'latin1');
  }

  private page(index?: number): string[] {
    if (this.pages.length === 0) this.addPage();
    const page = this.pages[index ?? this.pages.length - 1];
    if (!page) throw new Error(`Página ${index} não existe.`);
    return page;
  }
}
