import "server-only";

import { notFound, permanentRedirect } from "next/navigation";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";
import { getPublicProfile, unitPath, type PublicProfile } from "@/lib/public-profile";
import { menuIsAvailable, type WeeklyPeriod } from "@/lib/menu/schedule";
import { resolveContextualPrice, type ContextualPrice } from "@/lib/menu/pricing";

type MenuRow = {
  id: string;
  slug: string;
  name: string;
  description: string | null;
  hours: WeeklyPeriod[];
};

export type MenuSummary = MenuRow & { href: string; availableNow: boolean };
export type MenuContext = { profile: PublicProfile; menu: MenuSummary };
export type PublicCategory = {
  id: string;
  slug: string;
  parent_id: string | null;
  name: string;
  sort_order: number;
  is_highlight: boolean;
  href: string;
};

export type PublicMedia = { id: string; type: "photo" | "video"; url: string; alt: string; isCover: boolean };
export type PublicProduct = {
  id: string;
  slug: string;
  name: string;
  description: string;
  href: string;
  categoryIds: string[];
  categoryOrder: Record<string, number>;
  likes: number;
  comments: number;
  dietary: { name: string; slug: string }[];
  media: PublicMedia[];
  price: number | null;
  hasPrices: boolean;
  variants: { id: string; name: string; price: number | null }[];
  availability: "available" | "unavailable_hidden" | "unavailable_visible";
};

type ProductRow = {
  id: string;
  slug: string;
  name: string;
  description: string;
  has_prices: boolean;
  variants: { id: string; name: string; sort_order: number }[];
  media: { id: string; media_type: "photo" | "video"; alt_text: string | null; is_cover: boolean; sort_order: number }[];
  dietary: { tag: { name: string; slug: string } }[];
};

type QueryError = { message: string };

async function readAll<T>(query: (from: number, to: number) => PromiseLike<{ data: T[] | null; error: QueryError | null }>) {
  const size = 500;
  const results: T[] = [];

  while (true) {
    const { data, error } = await query(results.length, results.length + size - 1);
    if (error) throw new Error(error.message);
    if (!data) throw new Error("A consulta ao cardápio não retornou dados.");
    results.push(...data);
    if (data.length < size) return results;
  }
}

export async function getUnitMenus(profile: PublicProfile) {
  const { brand, unit } = profile;
  if (!unit) return [];

  const client = createSupabaseAdminClient();
  const rows = await readAll<{ menu: MenuRow; sort_order: number }>((from, to) => client.from("unit_menus")
    .select("sort_order,menu:menus!inner(id,slug,name,description,hours:menu_hours(day_of_week,opens_at,closes_at))")
    .eq("restaurant_id", brand.id)
    .eq("unit_id", unit.id)
    .eq("enabled", true)
    .eq("menu.publication_status", "published")
    .order("sort_order")
    .order("menu_id")
    .range(from, to)
    .overrideTypes<{ menu: MenuRow; sort_order: number }[], { merge: false }>());

  return rows.map(({ menu }): MenuSummary => ({
    ...menu,
    href: `${unitPath(brand, unit)}/cardapios/${menu.slug}`,
    availableNow: menuIsAvailable(menu.hours, unit.time_zone),
  }));
}

export async function getMenuContext(brandSlug: string, unitSlug: string, menuSlug: string): Promise<MenuContext> {
  const profile = await getPublicProfile(brandSlug, unitSlug, false);
  if (!profile.unit) notFound();

  const menus = await getUnitMenus(profile);
  let menu = menus.find((item) => item.slug === menuSlug);

  if (!menu) {
    const { data, error } = await createSupabaseAdminClient().from("menu_slug_history")
      .select("menu_id")
      .eq("restaurant_id", profile.brand.id)
      .eq("slug", menuSlug)
      .maybeSingle();
    if (error) throw new Error(error.message);
    menu = menus.find((item) => item.id === data?.menu_id);
  }

  if (!menu) notFound();
  return { profile, menu };
}

export async function getMenuCatalog({ profile, menu }: MenuContext) {
  const unit = profile.unit;
  if (!unit) notFound();
  const { brand } = profile;
  const client = createSupabaseAdminClient();

  const [categoryRows, productRows, categoryLinks, availabilityRows] = await Promise.all([
    readAll<Omit<PublicCategory, "href">>((from, to) => client.from("menu_categories")
      .select("id,slug,parent_id,name,sort_order,is_highlight")
      .eq("restaurant_id", brand.id).eq("menu_id", menu.id)
      .order("sort_order").order("id").range(from, to)),
    readAll<{ product: ProductRow; sort_order: number }>((from, to) => client.from("menu_products")
      .select(`sort_order,product:products!inner(
        id,slug,name,description,has_prices,
        variants:product_variants(id,name,sort_order),
        media:product_media(id,media_type,alt_text,is_cover,sort_order),
        dietary:product_dietary_characteristics(tag:dietary_characteristics!inner(name,slug))
      )`)
      .eq("restaurant_id", brand.id).eq("menu_id", menu.id)
      .eq("product.publication_status", "published")
      .eq("product.dietary.tag.active", true)
      .order("sort_order").order("product_id").range(from, to)
      .overrideTypes<{ product: ProductRow; sort_order: number }[], { merge: false }>()),
    readAll<{ category_id: string; product_id: string; sort_order: number }>((from, to) => client.from("menu_category_products")
      .select("category_id,product_id,sort_order")
      .eq("restaurant_id", brand.id).eq("menu_id", menu.id)
      .order("category_id").order("product_id").range(from, to)),
    readAll<{ product_id: string; availability: PublicProduct["availability"] }>((from, to) => client.from("unit_menu_product_availability")
      .select("product_id,availability")
      .eq("restaurant_id", brand.id).eq("unit_id", unit.id).eq("menu_id", menu.id)
      .order("product_id").range(from, to)),
  ]);

  const prices: ContextualPrice[] = [];
  const pricedIds = productRows.filter(({ product }) => product.has_prices).map(({ product }) => product.id);

  for (let offset = 0; offset < pricedIds.length; offset += 100) {
    const ids = pricedIds.slice(offset, offset + 100);
    const records = await readAll<ContextualPrice>((from, to) => client.from("product_prices")
      .select("product_id,variant_id,menu_id,unit_id,amount_minor")
      .eq("restaurant_id", brand.id).in("product_id", ids)
      .order("id").range(from, to));
    prices.push(...records);
  }

  const categories = categoryRows.map((category) => ({
    ...category,
    href: `${menu.href}/categorias/${category.slug}`,
  }));
  const categoriesByProduct = new Map<string, string[]>();
  const categoryOrders = new Map<string, Record<string, number>>();
  const availabilityByProduct = new Map(availabilityRows.map((row) => [row.product_id, row.availability]));
  for (const link of categoryLinks) {
    const list = categoriesByProduct.get(link.product_id) ?? [];
    list.push(link.category_id);
    categoriesByProduct.set(link.product_id, list);
    const order = categoryOrders.get(link.product_id) ?? {};
    order[link.category_id] = link.sort_order;
    categoryOrders.set(link.product_id, order);
  }

  const totals = new Map<string, { likes: number; comments: number }>();
  for (let offset = 0; offset < productRows.length; offset += 100) {
    const { data, error } = await client.rpc("product_engagement_totals", {
      target_brand: brand.id, target_products: productRows.slice(offset, offset + 100).map(row => row.product.id),
    });
    if (error) throw new Error(error.message);
    for (const row of data ?? []) totals.set(row.product_id, { likes: Number(row.likes), comments: Number(row.comments) });
  }

  const products = productRows.flatMap(({ product }): PublicProduct[] => {
    const categoryIds = categoriesByProduct.get(product.id) ?? [];
    if (!categoryIds.length) return [];

    const price = (variantId: string | null) => resolveContextualPrice(prices, product, variantId, menu.id, unit.id);
    return [{
      id: product.id,
      slug: product.slug,
      name: product.name,
      description: product.description,
      href: `${menu.href}/produtos/${product.slug}`,
      categoryIds,
      categoryOrder: categoryOrders.get(product.id) ?? {},
      likes: totals.get(product.id)?.likes ?? 0,
      comments: totals.get(product.id)?.comments ?? 0,
      dietary: product.dietary.map((item) => item.tag),
      media: [...product.media].sort((a, b) => Number(b.is_cover) - Number(a.is_cover) || Number(b.media_type === "video") - Number(a.media_type === "video") || a.sort_order - b.sort_order || a.id.localeCompare(b.id)).map((media) => ({
        id: media.id,
        type: media.media_type,
        url: `/media/product/${media.id}`,
        alt: media.alt_text || product.name,
        isCover: media.is_cover,
      })),
      price: price(null),
      hasPrices: product.has_prices,
      variants: [...product.variants].sort((a, b) => a.sort_order - b.sort_order).map((variant) => ({
        id: variant.id,
        name: variant.name,
        price: price(variant.id),
      })),
      availability: availabilityByProduct.get(product.id) ?? "available",
    }];
  });

  return { categories, products };
}

export async function getMenuProduct(context: MenuContext, productSlug: string) {
  const catalog = await getMenuCatalog(context);
  let product = catalog.products.find((item) => item.slug === productSlug);
  if (!product) {
    const { data, error } = await createSupabaseAdminClient().from("product_slug_history")
      .select("product_id").eq("restaurant_id", context.profile.brand.id).eq("slug", productSlug).maybeSingle();
    if (error) throw new Error(error.message);
    product = catalog.products.find((item) => item.id === data?.product_id);
  }
  if (!product) notFound();
  return product;
}

export async function getMenuCategory(context: MenuContext, categorySlug: string) {
  const catalog = await getMenuCatalog(context);
  let category = catalog.categories.find((item) => item.slug === categorySlug);
  if (!category) {
    const { data, error } = await createSupabaseAdminClient().from("menu_category_slug_history")
      .select("category_id").eq("menu_id", context.menu.id).eq("slug", categorySlug).maybeSingle();
    if (error) throw new Error(error.message);
    category = catalog.categories.find((item) => item.id === data?.category_id);
  }
  if (!category) notFound();
  return { ...catalog, category };
}

export function redirectHistoricalPath(requestedPath: string, canonicalPath: string) {
  if (requestedPath !== canonicalPath) permanentRedirect(canonicalPath);
}
