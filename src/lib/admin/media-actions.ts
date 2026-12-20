"use server";

import { requireRestaurantScope } from "@/lib/auth/access";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { mediaFormat } from "@/lib/media/formats";
import { ensureDatabase, submitChange } from "./feedback";

function uploadFailure(error: unknown) {
  return { error: error instanceof Error ? error.message : "Não foi possível concluir o upload." };
}

export async function registerProductMedia(restaurantId: string, productId: string, objectPath: string, altText: string) {
  await requireRestaurantScope(restaurantId, { shared: true });
  try {
    if (!objectPath.startsWith(`${restaurantId}/${productId}/`)) throw new Error("Arquivo fora do caminho autorizado.");
    const client = await createSupabaseServerClient();
    const result = await client.from("products").select("id,name").eq("id", productId).eq("restaurant_id", restaurantId).maybeSingle();
    if (result.error || !result.data) throw new Error("Produto não encontrado.");

    const existing = await client.from("product_media").select("id").eq("storage_path", objectPath).maybeSingle();
    if (existing.error) throw new Error(existing.error.message);
    if (existing.data) return { error: null };

    const { data: file, error } = await client.storage.from("menu-media-originals").info(objectPath);
    if (error || !file || !file.size || !file.contentType) throw new Error("Arquivo não localizado no armazenamento.");
    const format = mediaFormat(file.contentType);
    if (!format) throw new Error("Use fotos JPEG, PNG ou WebP ou vídeos MP4 ou WebM.");

    ensureDatabase(await client.from("product_media").insert({
      restaurant_id: restaurantId, product_id: productId, storage_path: objectPath, media_type: format.kind,
      content_type: file.contentType, byte_size: file.size, alt_text: altText.trim() || result.data.name,
    }));
    return { error: null };
  } catch (error) { return uploadFailure(error); }
}

export async function saveBrandAsset(restaurantId: string, kind: "logo" | "cover", objectPath: string) {
  await requireRestaurantScope(restaurantId, { shared: true });
  try {
    if (!objectPath.startsWith(`${restaurantId}/assets/`) || !["logo", "cover"].includes(kind)) throw new Error("Arquivo fora do caminho autorizado.");

    const client = await createSupabaseServerClient();
    const [file, limits, previous] = await Promise.all([
      client.storage.from("restaurant-assets").info(objectPath),
      client.from("platform_media_limits").select("max_photo_bytes").eq("singleton", true).single(),
      client.from("restaurants").select("logo_path,cover_path").eq("id", restaurantId).single(),
    ]);

    if (file.error || !file.data?.size || !file.data.contentType || mediaFormat(file.data.contentType)?.kind !== "photo") {
      throw new Error("Selecione uma foto JPEG, PNG ou WebP válida.");
    }
    if (limits.error || file.data.size > limits.data.max_photo_bytes) throw new Error("A foto ultrapassa o limite de tamanho configurado.");

    if (previous.error) throw new Error(previous.error.message);
    const oldPath = kind === "logo" ? previous.data.logo_path : previous.data.cover_path;
    ensureDatabase(await client.from("restaurants").update(kind === "logo" ? { logo_path: objectPath } : { cover_path: objectPath }).eq("id", restaurantId));
    if (oldPath && oldPath !== objectPath) await client.storage.from("restaurant-assets").remove([oldPath]);
    return { error: null };
  } catch (error) { return uploadFailure(error); }
}

export async function setProductCover(restaurantId: string, productId: string, mediaId: string) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`/admin/${restaurantId}/produtos/${productId}`, async () => {
    ensureDatabase(await client.rpc("set_product_cover", { target_product: productId, target_media: mediaId }));
  });
}

export async function removeProductMedia(restaurantId: string, productId: string, mediaId: string) {
  await requireRestaurantScope(restaurantId, { shared: true });
  const client = await createSupabaseServerClient();
  await submitChange(`/admin/${restaurantId}/produtos/${productId}`, async () => {
    const { data, error } = await client.from("product_media").delete()
      .eq("id", mediaId).eq("product_id", productId).eq("restaurant_id", restaurantId).select("storage_path").maybeSingle();
    if (error || !data) throw new Error(error?.message ?? "Mídia não encontrada.");
    const removal = await client.storage.from("menu-media-originals").remove([data.storage_path]);
    if (removal.error) console.error("A mídia foi desvinculada, mas a remoção do arquivo falhou.");
  });
}
