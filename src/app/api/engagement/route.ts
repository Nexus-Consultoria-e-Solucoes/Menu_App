import { NextResponse, type NextRequest } from "next/server";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { getActor } from "@/lib/auth/access";

const uuid = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
const isId = (value: unknown): value is string => typeof value === "string" && uuid.test(value);
const failure = (message: string, status: number) => NextResponse.json({ message }, { status });

async function summary(restaurantId: string, productId: string) {
  const admin = createSupabaseAdminClient();
  const { data, error } = await admin.rpc("product_engagement_totals", { target_brand: restaurantId, target_products: [productId] });
  if (error) throw error;
  return data?.[0] ? { likes: Number(data[0].likes), comments: Number(data[0].comments) } : null;
}

export async function GET(request: NextRequest) {
  const restaurantId = request.nextUrl.searchParams.get("restaurantId");
  const productId = request.nextUrl.searchParams.get("productId");
  const offsetValue = Number(request.nextUrl.searchParams.get("offset") ?? "0");
  if (!isId(restaurantId) || !isId(productId) || !Number.isSafeInteger(offsetValue) || offsetValue < 0) return failure("Produto inválido.", 400);
  try {
    const totals = await summary(restaurantId, productId);
    if (!totals) return failure("Produto indisponível.", 404);
    const actor = await getActor();
    const admin = createSupabaseAdminClient();
    const { data, error } = await admin.from("product_comments").select("id,author_name,body,created_at,user_id")
      .eq("restaurant_id", restaurantId).eq("product_id", productId)
      .order("created_at", { ascending: false }).order("id").range(offsetValue, offsetValue + 49);
    if (error) throw error;
    let displayName: string | null = null;
    let liked = false;
    if (actor?.hasCustomerProfile) {
      const client = await createSupabaseServerClient();
      const [profile, like] = await Promise.all([
        client.from("customer_profiles").select("display_name").eq("user_id", actor.id).maybeSingle(),
        client.from("product_likes").select("product_id").eq("product_id", productId).eq("user_id", actor.id).maybeSingle(),
      ]);
      if (profile.error || like.error) throw profile.error ?? like.error;
      displayName = profile.data?.display_name ?? null;
      liked = Boolean(like.data);
    }
    return NextResponse.json({ ...totals, liked, displayName, entries: data.map(comment => ({
      id: comment.id, name: comment.author_name, body: comment.body, createdAt: comment.created_at, own: actor?.id === comment.user_id,
    })) });
  } catch { return failure("Não foi possível consultar as interações.", 503); }
}

export async function POST(request: NextRequest) {
  const origin = request.headers.get("origin");
  const fetchSite = request.headers.get("sec-fetch-site");
  if ((fetchSite && fetchSite !== "same-origin") || (!fetchSite && origin !== request.nextUrl.origin)) return failure("Origem inválida.", 403);
  const actor = await getActor();
  if (!actor?.hasCustomerProfile) return failure("Entre na sua conta de cliente.", 401);
  let input: Record<string, unknown>;
  try { input = await request.json(); } catch { return failure("Solicitação inválida.", 400); }
  if (!input || !isId(input.restaurantId) || !isId(input.productId)) return failure("Produto inválido.", 400);
  const { restaurantId, productId, action } = input;
  try {
    if (!await summary(restaurantId, productId)) return failure("Produto indisponível.", 404);
    const client = await createSupabaseServerClient();
    if (action === "like") {
      if (typeof input.liked !== "boolean") return failure("Curtida inválida.", 400);
      const result = input.liked
        ? await client.from("product_likes").insert({ restaurant_id: restaurantId, product_id: productId })
        : await client.from("product_likes").delete().eq("product_id", productId).eq("user_id", actor.id);
      if (result.error && !(input.liked && result.error.code === "23505")) throw result.error;
    } else if (action === "comment") {
      const body = typeof input.body === "string" ? input.body.trim() : "";
      if (!body) return failure("Escreva um comentário.", 400);
      const { data: profile, error } = await client.from("customer_profiles").select("display_name").eq("user_id", actor.id).single();
      if (error) throw error;
      if (!profile.display_name) {
        const name = typeof input.name === "string" ? input.name.trim() : "";
        if (!name) return failure("Informe seu nome público.", 400);
        const saved = await client.from("customer_profiles").update({ display_name: name }).eq("user_id", actor.id);
        if (saved.error) throw saved.error;
      }
      const result = await client.from("product_comments").insert({ restaurant_id: restaurantId, product_id: productId, body });
      if (result.error) throw result.error;
    } else if (action === "remove" && isId(input.commentId)) {
      const result = await client.from("product_comments").delete().eq("id", input.commentId).eq("product_id", productId).eq("user_id", actor.id);
      if (result.error) throw result.error;
    } else return failure("Ação inválida.", 400);
    return NextResponse.json(await summary(restaurantId, productId));
  } catch { return failure("Não foi possível salvar a interação.", 503); }
}
