import { type NextRequest } from "next/server";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";

const uuid = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

function validId(value: unknown): value is string {
  return typeof value === "string" && uuid.test(value);
}

function deviceType(agent: string) {
  if (!agent) return "other";
  if (/ipad|tablet|android(?!.*mobile)/i.test(agent)) return "tablet";
  if (/mobile|iphone|ipod|android/i.test(agent)) return "mobile";
  return /windows|macintosh|linux|cros/i.test(agent) ? "desktop" : "other";
}

function referrerHost(value: unknown) {
  if (typeof value !== "string") return null;
  try {
    const url = new URL(value);
    return ["http:", "https:"].includes(url.protocol) ? url.hostname.toLowerCase() : null;
  } catch { return null; }
}

export async function POST(request: NextRequest) {
  const origin = request.headers.get("origin");
  const fetchSite = request.headers.get("sec-fetch-site");
  const sameOrigin = fetchSite === "same-origin" || (origin !== null && [request.nextUrl.origin, process.env.NEXT_PUBLIC_SITE_URL].includes(origin));
  if (!sameOrigin || (fetchSite && fetchSite !== "same-origin")) return new Response(null, { status: 403 });
  const agent = request.headers.get("user-agent") ?? "";
  if (/bot|crawler|spider|slurp|preview|facebookexternalhit|bingpreview/i.test(agent)) return new Response(null, { status: 204 });

  const input = await request.text();
  if (input.length > 4096) return new Response(null, { status: 413 });
  let payload: Record<string, unknown>;
  try { payload = JSON.parse(input); } catch { return new Response(null, { status: 400 }); }
  if (!payload || typeof payload !== "object" || !validId(payload.id) || !validId(payload.restaurantId)) return new Response(null, { status: 400 });
  const dimensions = [payload.unitId, payload.menuId, payload.categoryId, payload.productId];
  if (dimensions.some((value) => value !== undefined && !validId(value))) return new Response(null, { status: 400 });

  const client = createSupabaseAdminClient();
  const args = {
    event_id: payload.id, target_restaurant: payload.restaurantId,
    target_unit: payload.unitId ?? null, target_menu: payload.menuId ?? null,
    target_category: payload.categoryId ?? null, target_product: payload.productId ?? null,
    visitor_device: deviceType(agent), source_host: referrerHost(payload.referrer),
  };
  const duration = payload.durationMs;
  if (duration !== undefined && (typeof duration !== "number" || !Number.isSafeInteger(duration) || duration < 0)) return new Response(null, { status: 400 });
  const { data, error } = payload.direct === true
    ? await client.rpc("record_product_page_focus", { ...args, focus_duration_ms: duration ?? null })
    : payload.feed === true
    ? await client.rpc("record_feed_event", { ...args, focus_duration_ms: duration ?? null })
    : await client.rpc("record_analytics_page", args);
  if (error) return new Response(null, { status: 503 });
  return new Response(null, { status: data ? 204 : 400 });
}
