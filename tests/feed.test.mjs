import test from 'node:test';
import assert from 'node:assert/strict';
import { filterFeedProducts, resolveFeedSelection } from '../src/lib/menu/feed.ts';

const categories = [
  { id: 'highlights', is_highlight: true, parent_id: null },
  { id: 'food', is_highlight: false, parent_id: null },
  { id: 'pizza', is_highlight: false, parent_id: 'food' },
  { id: 'coffee', is_highlight: false, parent_id: null },
];
const products = [
  { id: 'pizza', name: 'Pizza', description: 'Muçarela', availability: 'available', categoryIds: ['pizza', 'highlights'], categoryOrder: { highlights: 2 }, dietary: [] },
  { id: 'salad', name: 'Salada', description: 'Alface', availability: 'unavailable_visible', categoryIds: ['food', 'highlights'], categoryOrder: { highlights: 1 }, dietary: [{ slug: 'vegetariano' }] },
  { id: 'coffee', name: 'Café', description: 'Coado', availability: 'available', categoryIds: ['coffee'], categoryOrder: {}, dietary: [] },
];

test('Destaques inicia na ordem configurada e mantém produtos indisponíveis sinalizados', () => {
  assert.equal(resolveFeedSelection(categories, products, null, false), 'highlights');
  assert.deepEqual(filterFeedProducts(products, categories, 'highlights', '', '').map(product => product.id), ['salad', 'pizza']);
});

test('Destaques ocultos selecionam a primeira categoria com produtos visíveis', () => {
  const hidden = products.map(product => product.categoryIds.includes('highlights') ? { ...product, availability: 'unavailable_hidden' } : product);
  assert.equal(resolveFeedSelection(categories, hidden, null, false), 'coffee');
  assert.equal(resolveFeedSelection(categories, hidden, 'pizza', false), 'pizza');
  assert.deepEqual(filterFeedProducts(hidden, categories, 'highlights', '', ''), []);
});

test('Busca a partir de Destaques considera todo o cardápio e mantém filtros das outras categorias', () => {
  assert.deepEqual(filterFeedProducts(products, categories, 'highlights', 'cafe', '').map(product => product.id), ['coffee']);
  assert.deepEqual(filterFeedProducts(products, categories, 'food', '', '').map(product => product.id), ['pizza', 'salad']);
  assert.deepEqual(filterFeedProducts(products, categories, 'highlights', '', 'vegetariano').map(product => product.id), ['salad']);
});
