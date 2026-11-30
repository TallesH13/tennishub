/**
 * Letras com acento e as versões sem acento, na mesma ordem. O SQL usa a mesma
 * tabela em `translate(...)` para comparar nomes sem diferenciar acentos (RF08).
 */
export const ACCENTED_LETTERS = 'ÁÀÂÃÄÅáàâãäåÉÈÊËéèêëÍÌÎÏíìîïÓÒÔÕÖóòôõöÚÙÛÜúùûüÇçÑñÝýÿ';
export const PLAIN_LETTERS = 'AAAAAAaaaaaaEEEEeeeeIIIIiiiiOOOOOoooooUUUUuuuuCcNnYyy';

export type ClientSearch = {
  /** Padrão `LIKE` para o nome já sem acentos e em minúsculas. */
  namePattern: string;
  /** Padrão `LIKE` para o telefone, ou `null` quando a busca não tem dígitos. */
  phonePattern: string | null;
};

function escapeLike(value: string): string {
  return value.replace(/[\\%_]/g, (char) => `\\${char}`);
}

export function normalizeName(value: string): string {
  return value.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().trim().replace(/\s+/g, ' ');
}

/**
 * Busca de cliente por parte do nome ou do telefone. O telefone aceita qualquer
 * formatação, porque só os dígitos entram na comparação (D07).
 */
export function clientSearch(term: string): ClientSearch {
  const digits = term.replace(/\D/g, '');
  return {
    namePattern: `%${escapeLike(normalizeName(term))}%`,
    phonePattern: digits === '' ? null : `%${digits}%`,
  };
}
