/** Upper-case, strip spaces, dashes, dots and slashes: used for exact SKU match and duplicate checks. */
export function normalizeSku(sku: string): string {
  return sku
    .normalize('NFKC')
    .toUpperCase()
    .replace(/[\s\-./_]+/g, '');
}
