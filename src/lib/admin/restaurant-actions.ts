"use server";

import { requireRestaurantScope } from "@/lib/auth/access";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { palettes } from "@/lib/theme/palettes";
import { typographyPresets } from "@/lib/theme/typography";
import { ensureDatabase, submitChange } from "./feedback";
import { formCoordinates, formInteger, formPairs, formPrice, formRequired, formSlug, formValue } from "./forms";

const workspace = (restaurantId: string) => `/admin/${restaurantId}`;

export async function saveBrandProfile(restaurantId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/perfil`, async () => {
    const palette = formRequired(data, "palette");
    const typography = formRequired(data, "typography");
    if (!Object.hasOwn(palettes, palette) || !Object.hasOwn(typographyPresets, typography)) {
      throw new Error("Selecione uma configuração visual disponível.");
    }
    ensureDatabase(await client.from("restaurants").update({
      name: formRequired(data, "name"), description: formValue(data, "description") || null,
      contacts: formPairs(data, "contacts"), social_links: formPairs(data, "social_links"),
      theme: { palette, typography },
    }).eq("id", restaurantId));
  });
}

export async function saveBrandCuisines(restaurantId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/perfil`, async () => {
    const ids = data.getAll("cuisine_ids").filter((value): value is string => typeof value === "string");
    ensureDatabase(await client.rpc("replace_brand_cuisines", { target_restaurant: restaurantId, target_ids: ids }));
  });
}

export async function saveUnitProfile(restaurantId: string, unitId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { unitId });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/unidades/${unitId}`, async () => {
    const timeZone = formRequired(data, "time_zone");
    new Intl.DateTimeFormat("pt-BR", { timeZone }).format();
    ensureDatabase(await client.from("restaurant_units").update({
      name: formRequired(data, "name"), slug: formSlug(data), address_line: formRequired(data, "address_line"),
      address_complement: formValue(data, "address_complement") || null, district: formValue(data, "district") || null,
      city: formRequired(data, "city"), state: formValue(data, "state") || null,
      postal_code: formValue(data, "postal_code") || null, time_zone: timeZone, contacts: formPairs(data, "contacts"),
      ...formCoordinates(data),
    }).eq("restaurant_id", restaurantId).eq("id", unitId));
  });
}

function scheduleValues(data: FormData) {
  const day = formInteger(data, "day_of_week");
  const opens = formRequired(data, "opens_at");
  const closes = formRequired(data, "closes_at");
  if (day > 6 || !/^([01]\d|2[0-3]):[0-5]\d$/.test(opens) || !/^([01]\d|2[0-3]):[0-5]\d$/.test(closes)) {
    throw new Error("Informe um dia e horários válidos.");
  }
  return { day_of_week: day, opens_at: opens, closes_at: closes };
}

export async function addUnitHour(restaurantId: string, unitId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { unitId });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/unidades/${unitId}`, async () => {
    ensureDatabase(await client.from("restaurant_unit_hours").insert({ restaurant_id: restaurantId, unit_id: unitId, ...scheduleValues(data) }));
  });
}

export async function removeUnitHour(restaurantId: string, unitId: string, hourId: string) {
  await requireRestaurantScope(restaurantId, { unitId });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/unidades/${unitId}`, async () => {
    ensureDatabase(await client.from("restaurant_unit_hours").delete().eq("id", hourId).eq("unit_id", unitId).eq("restaurant_id", restaurantId));
  });
}

export async function setUnitMenu(restaurantId: string, unitId: string, menuId: string, enabled: boolean) {
  await requireRestaurantScope(restaurantId, { unitId });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/unidades/${unitId}`, async () => {
    ensureDatabase(await client.from("unit_menus").upsert({
      restaurant_id: restaurantId, unit_id: unitId, menu_id: menuId, enabled,
    }, { onConflict: "unit_id,menu_id" }));
  });
}

export async function createMenu(restaurantId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/cardapios`, async () => {
    ensureDatabase(await client.from("menus").insert({
      restaurant_id: restaurantId, name: formRequired(data, "name"), slug: formSlug(data), description: formValue(data, "description") || null,
    }));
  }, "Cardápio criado em rascunho.");
}

export async function saveMenu(restaurantId: string, menuId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/cardapios/${menuId}`, async () => {
    const publication = formRequired(data, "publication_status");
    if (!['draft', 'published'].includes(publication)) throw new Error("Estado de publicação inválido.");
    ensureDatabase(await client.from("menus").update({
      name: formRequired(data, "name"), slug: formSlug(data), description: formValue(data, "description") || null,
      publication_status: publication,
    }).eq("id", menuId).eq("restaurant_id", restaurantId));
  });
}

export async function addMenuHour(restaurantId: string, menuId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/cardapios/${menuId}`, async () => {
    ensureDatabase(await client.from("menu_hours").insert({ restaurant_id: restaurantId, menu_id: menuId, ...scheduleValues(data) }));
  });
}

export async function removeMenuHour(restaurantId: string, menuId: string, hourId: string) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/cardapios/${menuId}`, async () => {
    ensureDatabase(await client.from("menu_hours").delete().eq("id", hourId).eq("menu_id", menuId).eq("restaurant_id", restaurantId));
  });
}

export async function saveCategory(restaurantId: string, menuId: string, categoryId: string | null, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/cardapios/${menuId}`, async () => {
    const values = { name: formRequired(data, "name"), slug: formSlug(data), parent_id: formValue(data, "parent_id") || null, sort_order: formInteger(data, "sort_order") };
    const table = client.from("menu_categories");
    ensureDatabase(await (categoryId
      ? table.update(values).eq("id", categoryId).eq("menu_id", menuId).eq("restaurant_id", restaurantId)
      : table.insert({ ...values, menu_id: menuId, restaurant_id: restaurantId })));
  });
}

export async function saveHighlights(restaurantId: string, menuId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/cardapios/${menuId}`, async () => {
    const products = data.getAll("highlight").filter((value): value is string => typeof value === "string");
    const ordered = products.map(id => ({ id, order: formInteger(data, `order_${id}`) }))
      .sort((a, b) => a.order - b.order).map(item => item.id);
    ensureDatabase(await client.rpc("replace_menu_highlights", { target_menu: menuId, target_products: ordered }));
  });
}

export async function moderateComment(restaurantId: string, productId: string, commentId: string) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/produtos/${productId}`, async () => {
    ensureDatabase(await client.from("product_comments").delete().eq("restaurant_id", restaurantId).eq("product_id", productId).eq("id", commentId));
  });
}

export async function createProduct(restaurantId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/produtos`, async () => {
    ensureDatabase(await client.from("products").insert({ restaurant_id: restaurantId, name: formRequired(data, "name"), slug: formSlug(data), description: formValue(data, "description") }));
  }, "Produto criado em rascunho.");
}

export async function saveProduct(restaurantId: string, productId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/produtos/${productId}`, async () => {
    const publication = formRequired(data, "publication_status");
    if (!["draft", "published"].includes(publication)) throw new Error("Estado de publicação inválido.");
    ensureDatabase(await client.from("products").update({ name: formRequired(data, "name"), slug: formSlug(data), description: formValue(data, "description"), publication_status: publication }).eq("id", productId).eq("restaurant_id", restaurantId));
  });
}

export async function setProductPricing(restaurantId: string, productId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/produtos/${productId}`, async () => {
    const providePrices = data.has("has_prices");
    const variantAmounts: Record<string, number> = {};
    if (providePrices) {
      const variants = await client.from("product_variants").select("id").eq("product_id", productId).eq("restaurant_id", restaurantId);
      if (variants.error) throw new Error(variants.error.message);
      for (const variant of variants.data) variantAmounts[variant.id] = formPrice(data, `variant_${variant.id}`);
    }
    ensureDatabase(await client.rpc("set_product_pricing", {
      target_product: productId, provide_prices: providePrices,
      product_amount: providePrices ? formPrice(data, "base_price") : null,
      variant_amounts: variantAmounts,
    }));
  });
}

export async function saveVariant(restaurantId: string, productId: string, variantId: string | null, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/produtos/${productId}`, async () => {
    const product = await client.from("products").select("has_prices").eq("id", productId).eq("restaurant_id", restaurantId).single();
    if (product.error) throw new Error(product.error.message);
    ensureDatabase(await client.rpc("save_product_variant", {
      target_product: productId, target_variant: variantId, variant_name: formRequired(data, "name"),
      variant_order: formInteger(data, "sort_order"), variant_amount: product.data.has_prices ? formPrice(data, "price") : null,
    }));
  });
}

export async function addProductCategory(restaurantId: string, menuId: string, categoryId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/cardapios/${menuId}`, async () => {
    const category = await client.from("menu_categories").select("id").eq("restaurant_id", restaurantId).eq("menu_id", menuId).eq("id", categoryId).eq("is_highlight", false).single();
    ensureDatabase(category);
    if (!category.data) throw new Error("Categoria inválida para este cardápio.");
    ensureDatabase(await client.rpc("assign_product_category", { target_product: formRequired(data, "product_id"), target_category: categoryId }));
  });
}

export async function removeProductCategory(restaurantId: string, menuId: string, categoryId: string, productId: string) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/cardapios/${menuId}`, async () => {
    ensureDatabase(await client.from("menu_category_products").delete().eq("product_id", productId).eq("category_id", categoryId).eq("restaurant_id", restaurantId).eq("menu_id", menuId));
  });
}

export async function saveProductDietary(restaurantId: string, productId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/produtos/${productId}`, async () => {
    const ids = data.getAll("dietary_ids").filter((value): value is string => typeof value === "string");
    ensureDatabase(await client.rpc("replace_product_dietary", { target_product: productId, target_ids: ids }));
  });
}

export async function saveContextPrice(restaurantId: string, menuId: string, productId: string, unitId: string | null, variantId: string | null, data: FormData) {
  await requireRestaurantScope(restaurantId, unitId ? { unitId } : { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/cardapios/${menuId}`, async () => {
    if (!formValue(data, "price")) {
      let query = client.from("product_prices").delete().eq("restaurant_id", restaurantId).eq("product_id", productId).eq("menu_id", menuId);
      query = unitId ? query.eq("unit_id", unitId) : query.is("unit_id", null);
      query = variantId ? query.eq("variant_id", variantId) : query.is("variant_id", null);
      ensureDatabase(await query);
      return;
    }
    ensureDatabase(await client.from("product_prices").upsert({ restaurant_id: restaurantId, product_id: productId, menu_id: menuId, unit_id: unitId, variant_id: variantId, amount_minor: formPrice(data, "price") }, { onConflict: "product_id,variant_id,menu_id,unit_id" }));
  });
}

export async function setProductAvailability(restaurantId: string, menuId: string, productId: string, unitId: string, data: FormData) {
  await requireRestaurantScope(restaurantId, { unitId });
  const client = await createSupabaseServerClient();
  await submitChange(`${workspace(restaurantId)}/cardapios/${menuId}`, async () => {
    const availability = formRequired(data, "availability");
    if (!["available", "unavailable_hidden", "unavailable_visible"].includes(availability)) throw new Error("Disponibilidade inválida.");
    ensureDatabase(await client.from("unit_menu_product_availability").upsert({ restaurant_id: restaurantId, product_id: productId, unit_id: unitId, menu_id: menuId, availability }, { onConflict: "unit_id,menu_id,product_id" }));
  });
}
