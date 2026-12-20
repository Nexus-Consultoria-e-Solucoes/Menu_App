"use server";

import { requireSuperAdmin } from "@/lib/auth/access";
import { siteOrigin } from "@/lib/auth/paths";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { ensureDatabase, submitChange } from "./feedback";
import { formCoordinates, formInteger, formPairs, formRequired, formSlug, formStatus, formValue } from "./forms";

export async function createRestaurant(data: FormData) {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  await submitChange("/super-admin/restaurantes", async () => {
    ensureDatabase(await client.from("restaurants").insert({
      name: formRequired(data, "name"), slug: formSlug(data), description: formValue(data, "description") || null,
      status: formStatus(data),
    }));
  }, "Restaurante cadastrado.");
}

export async function updateRestaurantCentral(restaurantId: string, data: FormData) {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  await submitChange(`/super-admin/restaurantes/${restaurantId}`, async () => {
    ensureDatabase(await client.from("restaurants").update({
      name: formRequired(data, "name"), slug: formSlug(data), status: formStatus(data),
      description: formValue(data, "description") || null,
    }).eq("id", restaurantId));
  });
}

export async function createRestaurantUnit(restaurantId: string, data: FormData) {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  await submitChange(`/super-admin/restaurantes/${restaurantId}`, async () => {
    const timeZone = formRequired(data, "time_zone");
    new Intl.DateTimeFormat("pt-BR", { timeZone }).format();
    ensureDatabase(await client.from("restaurant_units").insert({
      restaurant_id: restaurantId, slug: formSlug(data), name: formRequired(data, "name"),
      address_line: formRequired(data, "address_line"), city: formRequired(data, "city"),
      state: formValue(data, "state") || null, postal_code: formValue(data, "postal_code") || null,
      status: formStatus(data), time_zone: timeZone, contacts: formPairs(data, "contacts"),
      ...formCoordinates(data),
    }));
  }, "Unidade cadastrada.");
}

export async function updateUnitStatus(restaurantId: string, unitId: string, data: FormData) {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  await submitChange(`/super-admin/restaurantes/${restaurantId}`, async () => {
    ensureDatabase(await client.from("restaurant_units").update({ status: formStatus(data) })
      .eq("id", unitId).eq("restaurant_id", restaurantId));
  });
}

export async function changeRestaurantFeature(restaurantId: string, featureKey: string, data: FormData) {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  await submitChange(`/super-admin/restaurantes/${restaurantId}`, async () => {
    ensureDatabase(await client.from("restaurant_features").upsert({
      restaurant_id: restaurantId, feature_key: featureKey, enabled: formValue(data, "enabled") === "true",
    }, { onConflict: "restaurant_id,feature_key" }));
  });
}

export async function saveTaxonomy(kind: "cuisine_types" | "dietary_characteristics", itemId: string | null, data: FormData) {
  await requireSuperAdmin();
  if (kind !== "cuisine_types" && kind !== "dietary_characteristics") throw new Error("Classificação inválida.");
  const client = await createSupabaseServerClient();

  await submitChange("/super-admin/classificacoes", async () => {
    const values = { name: formRequired(data, "name"), slug: formSlug(data), active: formValue(data, "active") === "true" };
    const table = client.from(kind);
    ensureDatabase(await (itemId ? table.update(values).eq("id", itemId) : table.insert(values)));
  });
}

export async function updateMediaLimits(data: FormData) {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();
  await submitChange("/super-admin/configuracoes", async () => {
    const photos = formInteger(data, "max_photos_per_product");
    const photoSize = formInteger(data, "max_photo_mb", 1) * 1_000_000;
    const videos = formInteger(data, "max_videos_per_product");
    const videoSize = formInteger(data, "max_video_mb", 1) * 1_000_000;
    ensureDatabase(await client.from("platform_media_limits").update({
      max_photos_per_product: photos, max_photo_bytes: photoSize,
      max_videos_per_product: videos, max_video_bytes: videoSize,
    }).eq("singleton", true));
  });
}

async function findAuthUser(email: string) {
  const admin = createSupabaseAdminClient().auth.admin;
  const pageSize = 100;
  let page = 1;
  while (true) {
    const { data, error } = await admin.listUsers({ page, perPage: pageSize });
    if (error) throw new Error("Não foi possível consultar a conta.");
    const user = data.users.find((item) => item.email?.toLowerCase() === email.toLowerCase());
    if (user) return user;
    if (data.users.length < pageSize) return null;
    page += 1;
  }
}

export async function assignAdministrator(restaurantId: string, existingUserId: string | null, data: FormData) {
  await requireSuperAdmin();
  const client = await createSupabaseServerClient();

  await submitChange(`/super-admin/restaurantes/${restaurantId}`, async () => {
    const units = data.getAll("unit_ids").filter((value): value is string => typeof value === "string");
    const shared = data.has("manage_shared_content");
    const brand = await client.from("restaurants").select("id").eq("id", restaurantId).maybeSingle();
    if (brand.error || !brand.data) throw new Error("Restaurante inválido.");

    if (units.length) {
      const allowed = await client.from("restaurant_units").select("id").eq("restaurant_id", restaurantId).in("id", units);
      if (allowed.error || allowed.data.length !== new Set(units).size) throw new Error("Selecione apenas unidades da marca.");
    }

    let userId = existingUserId;
    if (!userId) {
      const email = formRequired(data, "email").toLowerCase();
      const existing = await findAuthUser(email);
      if (existing) {
        userId = existing.id;
      } else {
        const { data: invitation, error } = await createSupabaseAdminClient().auth.admin.inviteUserByEmail(email, {
          redirectTo: `${siteOrigin()}/auth/confirm`,
        });
        if (error || !invitation.user) throw new Error("Não foi possível criar o convite.");
        userId = invitation.user.id;
      }
    }

    ensureDatabase(await client.rpc("assign_restaurant_admin", {
      target_user: userId, target_restaurant: restaurantId, target_units: units, shared_content: shared,
    }));
  }, "Acesso administrativo configurado.");
}
