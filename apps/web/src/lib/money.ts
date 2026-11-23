export function formatMoney(minor: number | null | undefined, currency = 'USD') {
  return new Intl.NumberFormat('en-IN', { style: 'currency', currency }).format((minor || 0) / 100)
}
