import { describe, expect, it } from 'vitest';
import {
  ACCENTED_LETTERS,
  clientSearch,
  normalizeName,
  PLAIN_LETTERS,
} from '../../src/shared/search.js';

describe('Busca de cliente (unidade)', () => {
  it('a tabela de acentos do SQL bate letra a letra com a normalização do JavaScript', () => {
    expect([...ACCENTED_LETTERS]).toHaveLength([...PLAIN_LETTERS].length);
    expect(normalizeName(ACCENTED_LETTERS)).toBe(PLAIN_LETTERS.toLowerCase());
  });

  it('normaliza nome sem acentos, em minúsculas e com espaços simples', () => {
    expect(normalizeName('  JOÃO   Araújo ')).toBe('joao araujo');
  });

  it('busca o telefone só pelos dígitos', () => {
    expect(clientSearch('(31) 98888-7777')).toEqual({
      namePattern: '%(31) 98888-7777%',
      phonePattern: '%31988887777%',
    });
  });

  it('sem dígitos, não busca por telefone', () => {
    expect(clientSearch('Conceição').phonePattern).toBeNull();
  });

  it('escapa os curingas do LIKE', () => {
    expect(clientSearch('50%_a\\b').namePattern).toBe('%50\\%\\_a\\\\b%');
  });
});
