import "server-only";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";

export type DirectoryFilters = { nome: string; cidade: string; cozinha: string };
type Entry = { name: string; slug: string };
type Row = Entry & {
  address_line: string | null;
  address_complement: string | null;
  district: string | null;
  city: string | null;
  state: string | null;
  brand: Entry & { id: string; logo_path: string | null; cover_path: string | null; cuisines: Entry[] };
};

const alphabetical = new Intl.Collator("pt-BR", { sensitivity: "base" });
const normalize = (value: string) =>
  value.trim().normalize("NFD").replace(/\p{M}/gu, "").toLocaleLowerCase("pt-BR");

async function readUnits() {
  const client = createSupabaseAdminClient();
  const batchSize = 500;

  function batch(offset: number) {
    return client.from("restaurant_units")
      .select(`
        name, slug, address_line, address_complement, district, city, state,
        brand:restaurants!inner (
          id, name, slug, logo_path, cover_path, cuisines:cuisine_types (name, slug)
        )
      `)
      .eq("status", "active")
      .eq("brand.status", "active")
      .eq("brand.cuisines.active", true)
      .order("id")
      .range(offset, offset + batchSize - 1)
      .overrideTypes<Row[], { merge: false }>();
  }

  const rows: Row[] = [];
  while (true) {
    const { data, error } = await batch(rows.length);
    if (error) throw error;
    rows.push(...data);
    if (data.length < batchSize) return rows;
  }
}

export async function getDirectory(filters: DirectoryFilters) {
  const rows = await readUnits();
  const cities = new Map<string, string>();
  const cuisines = new Map<string, string>();
  const query = normalize(filters.nome);
  const city = normalize(filters.cidade);

  // As opções continuam disponíveis mesmo quando a combinação não tem resultados.
  const units = rows.flatMap((row) => {
    const { brand, name } = row;
    const cityKey = normalize(row.city ?? "");
    if (cityKey && row.city) cities.set(cityKey, row.city.trim());
    for (const cuisine of brand.cuisines) cuisines.set(cuisine.slug, cuisine.name);

    if (city && city !== cityKey) return [];
    if (query && !normalize(brand.name).includes(query) && !normalize(name).includes(query)) return [];
    if (filters.cozinha && !brand.cuisines.some((item) => item.slug === filters.cozinha)) return [];

    return [{
      href: `/${brand.slug}/unidades/${row.slug}`,
      brand: brand.name,
      image: brand.logo_path ? `/media/brand-logo/${brand.id}` :
        brand.cover_path ? `/media/brand-cover/${brand.id}` : null,
      name,
      cuisines: brand.cuisines.map(({ name }) => name).sort(alphabetical.compare),
      address: [
        row.address_line, row.address_complement, row.district,
        [row.city, row.state].filter(Boolean).join(" / "),
      ].filter(Boolean).join(", "),
    }];
  });

  units.sort((a, b) => alphabetical.compare(a.brand, b.brand) || alphabetical.compare(a.name, b.name));
  return {
    units,
    cities: [...cities.values()].sort(alphabetical.compare),
    cuisines: [...cuisines].sort((a, b) => alphabetical.compare(a[1], b[1])),
    selectedCity: cities.get(city) ?? filters.cidade,
  };
}

export type Directory = Awaited<ReturnType<typeof getDirectory>>;
