type Category = { id: string; name: string; parent_id: string | null };

export function categoryLabel(category: Category, categories: Category[]): string {
  const parent = categories.find((item) => item.id === category.parent_id);
  return parent ? `${categoryLabel(parent, categories)} / ${category.name}` : category.name;
}
