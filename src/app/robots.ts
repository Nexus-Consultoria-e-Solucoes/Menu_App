import type { MetadataRoute } from "next";
import { publicUrl } from "@/lib/profile-seo";

export default function robots(): MetadataRoute.Robots {
  return {
    rules: { userAgent: "*", allow: "/", disallow: ["/admin/", "/super-admin/", "/conta/", "/auth/", "/api/"] },
    sitemap: publicUrl("/sitemap.xml"),
  };
}
