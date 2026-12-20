import type { PublicCategory, PublicProduct } from "../public-menu";

function containsCategory(product: PublicProduct, selected: string, categories: PublicCategory[]) {
  const branch = new Set([selected]);
  for (let depth = 0; depth < 3; depth++) for (const category of categories) if (category.parent_id && branch.has(category.parent_id)) branch.add(category.id);
  return product.categoryIds.some(id => branch.has(id));
}

export function orderCategories(categories: PublicCategory[], parent: string | null = null, depth = 0): { category: PublicCategory; depth: number }[] {
  return categories.filter(category => category.parent_id === parent).sort((a, b) => Number(b.is_highlight) - Number(a.is_highlight) || a.sort_order - b.sort_order)
    .flatMap(category => [{ category, depth }, ...orderCategories(categories, category.id, depth + 1)]);
}

export function resolveFeedSelection(categories: PublicCategory[], products: PublicProduct[], initialCategory: string | null, all: boolean) {
  if (all) return null;
  if (initialCategory) return initialCategory;
  const visible = products.filter(product => product.availability !== "unavailable_hidden");
  const highlights = categories.find(category => category.is_highlight);
  if (highlights && visible.some(product => product.categoryIds.includes(highlights.id))) return highlights.id;
  return orderCategories(categories).find(({ category }) => !category.is_highlight && visible.some(product => containsCategory(product, category.id, categories)))?.category.id ?? highlights?.id ?? null;
}

const fold = (text: string) => text.normalize("NFD").replace(/\p{M}/gu, "").toLocaleLowerCase("pt-BR");

export function filterFeedProducts(products: PublicProduct[], categories: PublicCategory[], categoryId: string | null, query: string, dietary: string, direct = false) {
  const selected = categories.find(category => category.id === categoryId);
  const filtered = Boolean(query || dietary);
  const list = products.filter(product => (direct || product.availability !== "unavailable_hidden") &&
    (!categoryId || (filtered && selected?.is_highlight) || containsCategory(product, categoryId, categories)) &&
    (!query || fold(`${product.name} ${product.description}`).includes(fold(query))) && (!dietary || product.dietary.some(tag => tag.slug === dietary)));
  return selected?.is_highlight && !filtered ? list.sort((a, b) => (a.categoryOrder[selected.id] ?? 0) - (b.categoryOrder[selected.id] ?? 0)) : list;
}
