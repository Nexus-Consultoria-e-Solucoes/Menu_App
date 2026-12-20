import type { MetadataRoute } from "next";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";
import { getPublicProfile, unitPath } from "@/lib/public-profile";
import { getMenuCatalog, getUnitMenus } from "@/lib/public-menu";
import { publicUrl } from "@/lib/profile-seo";

export const dynamic = "force-dynamic";

export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  const client = createSupabaseAdminClient();
  const paths = ["/"];
  const batchSize = 100;
  for (let offset = 0; ; offset += batchSize) {
    const { data: brands, error } = await client.from("restaurants").select("slug").eq("status", "active").order("id").range(offset, offset + batchSize - 1);
    if (error) throw new Error(error.message);
    for (const row of brands) {
      const profile = await getPublicProfile(row.slug, undefined, false);
      paths.push(`/${profile.brand.slug}`);
      for (const unit of profile.brand.units) {
        paths.push(unitPath(profile.brand, unit));
        const context = { ...profile, unit };
        for (const menu of await getUnitMenus(context)) {
          paths.push(menu.href);
          const { categories, products } = await getMenuCatalog({ profile: context, menu });
          paths.push(...categories.map((category) => category.href));
          paths.push(...products.filter((product) => product.availability !== "unavailable_hidden").map((product) => product.href));
        }
      }
    }
    if (brands.length < batchSize) break;
  }
  return paths.map((path) => {
    const url = publicUrl(path);
    if (!url) throw new Error("Configure a URL pública do Menu App.");
    return { url };
  });
}
