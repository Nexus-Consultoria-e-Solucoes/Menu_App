import "server-only";

import { notFound } from "next/navigation";
import { requireRestaurantScope } from "@/lib/auth/access";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { dataOrThrow } from "./data";

export async function getWorkspace(restaurantId: string) {
  const actor = await requireRestaurantScope(restaurantId);
  const client = await createSupabaseServerClient();
  const [restaurant, units] = await Promise.all([
    client.from("restaurants").select("*").eq("id", restaurantId).maybeSingle(),
    client.from("restaurant_units").select("*").eq("restaurant_id", restaurantId).order("name"),
  ]);

  if (restaurant.error) throw new Error(restaurant.error.message);
  if (!restaurant.data) notFound();
  return { actor, restaurant: restaurant.data, units: dataOrThrow(units) };
}

export async function getBrandSettings(restaurantId: string) {
  const workspace = await getWorkspace(restaurantId);
  const client = await createSupabaseServerClient();
  const [cuisines, selected, limits] = await Promise.all([
    client.from("cuisine_types").select("id,name,active").eq("active", true).order("name"),
    client.from("restaurant_cuisines").select("cuisine_type_id").eq("restaurant_id", restaurantId),
    client.from("platform_media_limits").select("max_photo_bytes").eq("singleton", true).single(),
  ]);
  return { ...workspace, cuisines: dataOrThrow(cuisines), selectedCuisines: dataOrThrow(selected).map((row) => row.cuisine_type_id), limits: dataOrThrow(limits) };
}

export async function getCatalog(restaurantId: string) {
  await requireRestaurantScope(restaurantId);
  const client = await createSupabaseServerClient();
  const [menus, categories, products, units, assignments] = await Promise.all([
    client.from("menus").select("*").eq("restaurant_id", restaurantId).order("name"),
    client.from("menu_categories").select("*").eq("restaurant_id", restaurantId).order("sort_order").order("name"),
    client.from("products").select("*").eq("restaurant_id", restaurantId).order("name"),
    client.from("restaurant_units").select("id,name,slug,status").eq("restaurant_id", restaurantId).order("name"),
    client.from("unit_menus").select("unit_id,menu_id,enabled").eq("restaurant_id", restaurantId),
  ]);
  return { menus: dataOrThrow(menus), categories: dataOrThrow(categories), products: dataOrThrow(products), units: dataOrThrow(units), assignments: dataOrThrow(assignments) };
}

export async function getMenuEditor(restaurantId: string, menuId: string) {
  const catalog = await getCatalog(restaurantId);
  const menu = catalog.menus.find((item) => item.id === menuId);
  if (!menu) notFound();

  const client = await createSupabaseServerClient();
  const [hours, categoryProducts, menuProducts, prices, availability] = await Promise.all([
    client.from("menu_hours").select("*").eq("menu_id", menuId).eq("restaurant_id", restaurantId).order("day_of_week").order("opens_at"),
    client.from("menu_category_products").select("category_id,product_id,sort_order").eq("menu_id", menuId).eq("restaurant_id", restaurantId).order("sort_order"),
    client.from("menu_products").select("product_id,product:products!inner(variants:product_variants(id,name,sort_order))").eq("menu_id", menuId).eq("restaurant_id", restaurantId).order("sort_order")
      .overrideTypes<{ product_id: string; product: { variants: { id: string; name: string; sort_order: number }[] } }[], { merge: false }>(),
    client.from("product_prices").select("product_id,variant_id,unit_id,amount_minor").eq("menu_id", menuId).eq("restaurant_id", restaurantId),
    client.from("unit_menu_product_availability").select("product_id,unit_id,availability").eq("menu_id", menuId).eq("restaurant_id", restaurantId),
  ]);
  return { ...catalog, menu, hours: dataOrThrow(hours), categoryProducts: dataOrThrow(categoryProducts), menuProducts: dataOrThrow(menuProducts), prices: dataOrThrow(prices), availability: dataOrThrow(availability), categories: catalog.categories.filter((category) => category.menu_id === menuId) };
}

export async function getProductEditor(restaurantId: string, productId: string) {
  await requireRestaurantScope(restaurantId);
  const client = await createSupabaseServerClient();
  const results = await Promise.all([
    client.from("products").select("*").eq("id", productId).eq("restaurant_id", restaurantId).maybeSingle(),
    client.from("product_variants").select("*").eq("product_id", productId).eq("restaurant_id", restaurantId).order("sort_order"),
    client.from("product_prices").select("*").eq("product_id", productId).eq("restaurant_id", restaurantId).is("menu_id", null).is("unit_id", null),
    client.from("product_media").select("*").eq("product_id", productId).eq("restaurant_id", restaurantId).order("sort_order"),
    client.from("product_dietary_characteristics").select("dietary_characteristic_id").eq("product_id", productId).eq("restaurant_id", restaurantId),
    client.from("dietary_characteristics").select("id,name").eq("active", true).order("name"),
    client.from("platform_media_limits").select("max_photos_per_product,max_photo_bytes,max_videos_per_product,max_video_bytes").eq("singleton", true).single(),
  ]);
  const [productResult, variantResult, priceResult, mediaResult, selectedResult, dietaryResult, limitResult] = results;
  if (productResult.error) throw new Error(productResult.error.message);
  const product = productResult.data;
  if (!product) notFound();
  const variants = dataOrThrow(variantResult);
  const prices = dataOrThrow(priceResult);
  const media = dataOrThrow(mediaResult);
  const selectedDietary = dataOrThrow(selectedResult);
  const dietary = dataOrThrow(dietaryResult);
  const limits = dataOrThrow(limitResult);

  return { product, variants, prices, media, selectedDietary, dietary, limits };
}

export async function getUnitEditor(restaurantId: string, unitId: string) {
  await requireRestaurantScope(restaurantId, { unitId });
  const catalog = await getCatalog(restaurantId);
  const client = await createSupabaseServerClient();
  const [unit, hours] = await Promise.all([
    client.from("restaurant_units").select("*").eq("restaurant_id", restaurantId).eq("id", unitId).maybeSingle(),
    client.from("restaurant_unit_hours").select("*").eq("restaurant_id", restaurantId).eq("unit_id", unitId).order("day_of_week").order("opens_at"),
  ]);
  if (unit.error) throw new Error(unit.error.message);
  if (!unit.data) notFound();
  return { ...catalog, unit: unit.data, hours: dataOrThrow(hours) };
}
