import { NextResponse, type NextRequest } from "next/server";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";

const uuidPattern = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

export async function GET(request: NextRequest, { params }: { params: Promise<{ kind: string; id: string }> }) {
  const { kind, id } = await params;
  if (!uuidPattern.test(id)) return new Response(null, { status: 404 });

  const client = createSupabaseAdminClient();
  let bucket: string;
  let path: string | null = null;

  if (kind === "product") {
    const { data, error } = await client.from("product_media")
      .select("restaurant_id,storage_path,product:products!inner(publication_status,brand:restaurants!inner(status))")
      .eq("id", id)
      .eq("product.publication_status", "published").eq("product.brand.status", "active")
      .maybeSingle();
    if (error) return new Response(null, { status: 503 });
    if (data?.storage_path?.startsWith(`${data.restaurant_id}/`)) path = data.storage_path;
    bucket = "menu-media-originals";
  } else if (kind === "brand-logo" || kind === "brand-cover") {
    const { data, error } = await client.from("restaurants")
      .select("logo_path,cover_path").eq("id", id).eq("status", "active").maybeSingle();
    if (error) return new Response(null, { status: 503 });
    const candidate = kind === "brand-logo" ? data?.logo_path : data?.cover_path;
    if (candidate?.startsWith(`${id}/`)) path = candidate;
    bucket = "restaurant-assets";
  } else {
    return new Response(null, { status: 404 });
  }

  if (!path) return new Response(null, { status: 404 });

  const { data, error } = await client.storage.from(bucket).createSignedUrl(path, 300);
  if (error || !data) return new Response(null, { status: 404 });

  const signedUrl = new URL(data.signedUrl);
  if (["localhost", "127.0.0.1", "[::1]"].includes(signedUrl.hostname)) {
    try {
      const range = request.headers.get("range");
      const upstream = await fetch(signedUrl, { cache: "no-store", headers: range ? { Range: range } : undefined });
      const headers = new Headers({ "Cache-Control": "no-store" });
      for (const name of ["content-type", "content-length", "content-range", "accept-ranges", "etag", "last-modified"]) {
        const value = upstream.headers.get(name);
        if (value !== null) headers.set(name, value);
      }
      return new Response(upstream.body, { status: upstream.status, headers });
    } catch {
      return new Response(null, { status: 503 });
    }
  }

  const response = NextResponse.redirect(data.signedUrl, 302);
  response.headers.set("Cache-Control", "no-store");
  return response;
}
