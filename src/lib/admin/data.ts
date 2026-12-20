import "server-only";

import { notFound } from "next/navigation";
import { requireSuperAdmin } from "@/lib/auth/access";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";

export function dataOrThrow<T>(result: { data: T; error: { message: string } | null }): NonNullable<T> {
  if (result.error) throw new Error(result.error.message);
  if (result.data == null) throw new Error("A consulta não retornou dados.");
  return result.data;
}

export const statusLabel: Record<string, string> = { active: "Ativo", inactive: "Inativo", suspended: "Suspenso" };

export async function getRestaurants() {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  return dataOrThrow(await client.from("restaurants").select("id,name,slug,status,description").order("name"));
}

export async function getSuperOverview() {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  const [brands, active, units, products] = await Promise.all([
    client.from("restaurants").select("id", { count: "exact", head: true }),
    client.from("restaurants").select("id", { count: "exact", head: true }).eq("status", "active"),
    client.from("restaurant_units").select("id", { count: "exact", head: true }),
    client.from("products").select("id", { count: "exact", head: true }),
  ]);

  for (const result of [brands, active, units, products]) if (result.error) throw new Error(result.error.message);
  return { brands: brands.count ?? 0, active: active.count ?? 0, units: units.count ?? 0, products: products.count ?? 0 };
}

export async function getCentralRestaurant(restaurantId: string) {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  const [brandResult, unitsResult, adminsResult, accessResult, featuresResult, enabledResult] = await Promise.all([
    client.from("restaurants").select("id,name,slug,status,description").eq("id", restaurantId).maybeSingle(),
    client.from("restaurant_units").select("id,name,slug,status,address_line,city,state,time_zone").eq("restaurant_id", restaurantId).order("name"),
    client.from("restaurant_admins").select("user_id,manage_shared_content").eq("restaurant_id", restaurantId),
    client.from("restaurant_admin_units").select("user_id,unit_id").eq("restaurant_id", restaurantId),
    client.from("features").select("key,name,is_paid").order("name"),
    client.from("restaurant_features").select("feature_key,enabled").eq("restaurant_id", restaurantId),
  ]);

  if (brandResult.error) throw new Error(brandResult.error.message);
  if (!brandResult.data) notFound();

  const units = dataOrThrow(unitsResult);
  const access = dataOrThrow(accessResult);
  const features = dataOrThrow(featuresResult);
  const enabled = dataOrThrow(enabledResult);
  const authAdmin = createSupabaseAdminClient().auth.admin;

  const administrators = await Promise.all(dataOrThrow(adminsResult).map(async (admin) => {
    const { data, error } = await authAdmin.getUserById(admin.user_id);
    if (error) throw new Error("Não foi possível consultar o administrador.");
    return {
      ...admin,
      email: data.user?.email ?? "",
      unitIds: access.filter((item) => item.user_id === admin.user_id).map((item) => item.unit_id),
    };
  }));

  return {
    brand: brandResult.data, units, administrators,
    features: features.map((feature) => ({ ...feature, enabled: enabled.find((item) => item.feature_key === feature.key)?.enabled ?? false })),
  };
}

export async function getTaxonomies() {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  const [cuisines, dietary] = await Promise.all([
    client.from("cuisine_types").select("id,name,slug,active").order("name"),
    client.from("dietary_characteristics").select("id,name,slug,active").order("name"),
  ]);
  return { cuisines: dataOrThrow(cuisines), dietary: dataOrThrow(dietary) };
}

export async function getMediaLimits() {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  return dataOrThrow(await client.from("platform_media_limits").select("max_photos_per_product,max_photo_bytes,max_videos_per_product,max_video_bytes").eq("singleton", true).single());
}

export async function getStorageUsage() {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  const data = dataOrThrow(await client.rpc("platform_storage_usage"));
  if (!Array.isArray(data)) throw new Error("Não foi possível consultar o armazenamento.");
  return data as { bucket_name: string; files: number; bytes: number }[];
}
