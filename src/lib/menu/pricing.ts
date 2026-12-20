export type ContextualPrice = {
  product_id: string;
  variant_id: string | null;
  menu_id: string | null;
  unit_id: string | null;
  amount_minor: number;
};

export function resolveContextualPrice(
  prices: ContextualPrice[],
  product: { id: string; has_prices: boolean },
  variantId: string | null,
  menuId: string,
  unitId: string,
): number | null {
  if (!product.has_prices) return null;

  const matching = prices.filter((price) => price.product_id === product.id && price.variant_id === variantId);

  const unitPrice = matching.find((price) => price.menu_id === menuId && price.unit_id === unitId);
  const menuPrice = matching.find((price) => price.menu_id === menuId && price.unit_id === null);
  const basePrice = matching.find((price) => price.menu_id === null && price.unit_id === null);

  return (unitPrice ?? menuPrice ?? basePrice)?.amount_minor ?? null;
}

export function formatPrice(amountMinor: number, locale = "pt-BR", currency = "BRL") {
  return new Intl.NumberFormat(locale, { style: "currency", currency }).format(amountMinor / 100);
}
