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
  const [hours, categoryProducts, menuProducts] = await Promise.all([
    client.from("menu_hours").select("*").eq("menu_id", menuId).eq("restaurant_id", restaurantId).order("day_of_week").order("opens_at"),
    client.from("menu_category_products").select("category_id,product_id,sort_order").eq("menu_id", menuId).eq("restaurant_id", restaurantId).order("sort_order"),
    client.from("menu_products").select("product_id").eq("menu_id", menuId).eq("restaurant_id", restaurantId).order("sort_order"),
  ]);
  return { ...catalog, menu, hours: dataOrThrow(hours), categoryProducts: dataOrThrow(categoryProducts), menuProducts: dataOrThrow(menuProducts), categories: catalog.categories.filter((category) => category.menu_id === menuId) };
}

export async function getProductEditor(restaurantId: string, productId: string) {
  const catalog = await getCatalog(restaurantId);
  const product = catalog.products.find((item) => item.id === productId);
  if (!product) notFound();

  const client = await createSupabaseServerClient();
  const results = await Promise.all([
    client.from("product_variants").select("*").eq("product_id", productId).eq("restaurant_id", restaurantId).order("sort_order"),
    client.from("product_prices").select("*").eq("product_id", productId).eq("restaurant_id", restaurantId),
    client.from("product_media").select("*").eq("product_id", productId).eq("restaurant_id", restaurantId).order("sort_order"),
    client.from("menu_category_products").select("category_id,menu_id").eq("product_id", productId).eq("restaurant_id", restaurantId),
    client.from("menu_products").select("menu_id").eq("product_id", productId).eq("restaurant_id", restaurantId),
    client.from("product_dietary_characteristics").select("dietary_characteristic_id").eq("product_id", productId).eq("restaurant_id", restaurantId),
    client.from("dietary_characteristics").select("id,name").eq("active", true).order("name"),
    client.from("unit_menu_product_availability").select("unit_id,menu_id,availability").eq("product_id", productId).eq("restaurant_id", restaurantId),
    client.from("platform_media_limits").select("max_photos_per_product,max_photo_bytes,max_videos_per_product,max_video_bytes").eq("singleton", true).single(),
  ]);
  const [variantResult, priceResult, mediaResult, categoryResult, menuResult, selectedResult, dietaryResult, availabilityResult, limitResult] = results;
  const variants = dataOrThrow(variantResult);
  const prices = dataOrThrow(priceResult);
  const media = dataOrThrow(mediaResult);
  const categoryLinks = dataOrThrow(categoryResult);
  const menuLinks = dataOrThrow(menuResult);
  const selectedDietary = dataOrThrow(selectedResult);
  const dietary = dataOrThrow(dietaryResult);
  const availability = dataOrThrow(availabilityResult);
  const limits = dataOrThrow(limitResult);

  return { ...catalog, product, variants, prices, media, categoryLinks, menuLinks, selectedDietary, dietary, availability, limits };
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
