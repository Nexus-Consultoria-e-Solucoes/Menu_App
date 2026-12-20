import assert from "node:assert/strict";
import test from "node:test";
import { resolveContextualPrice } from "../src/lib/menu/pricing.ts";

const product = { id: "produto", has_prices: true };
const basePrice = {
  product_id: product.id,
  variant_id: null,
  menu_id: null,
  unit_id: null,
  amount_minor: 3000,
};

test("um produto sem preços não exibe valores de nenhum contexto", () => {
  const price = resolveContextualPrice(
    [basePrice], { ...product, has_prices: false }, null, "menu", "unidade",
  );
  assert.equal(price, null);
});

test("o preço mais específico prevalece e um valor zero continua válido", () => {
  const prices = [
    basePrice,
    { ...basePrice, menu_id: "menu", amount_minor: 3500 },
    { ...basePrice, menu_id: "menu", unit_id: "unidade", amount_minor: 0 },
  ];

  assert.equal(resolveContextualPrice(prices, product, null, "menu", "unidade"), 0);
  assert.equal(resolveContextualPrice(prices, product, null, "menu", "outra"), 3500);
  assert.equal(resolveContextualPrice(prices, product, null, "outro", "outra"), 3000);
});

test("uma variação recebe somente seus próprios preços", () => {
  const prices = [basePrice, { ...basePrice, variant_id: "grande", amount_minor: 4500 }];

  assert.equal(resolveContextualPrice(prices, product, "grande", "menu", "unidade"), 4500);
  assert.equal(resolveContextualPrice(prices, product, "pequena", "menu", "unidade"), null);
});
