import "server-only";

import { requireRestaurantScope, requireSuperAdmin } from "@/lib/auth/access";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { dataOrThrow } from "./data";

export type AnalyticsSearch = Promise<{ inicio?: string; fim?: string }>;
type Metric = { dimension: string; label: string; total: number };

function validDate(value?: string) {
  if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const date = new Date(`${value}T00:00:00Z`);
  return Number.isFinite(date.valueOf()) && date.toISOString().slice(0, 10) === value;
}

export async function getAnalytics(search: AnalyticsSearch, restaurantId?: string) {
  if (restaurantId) await requireRestaurantScope(restaurantId);
  else await requireSuperAdmin();

  const params = await search;
  const today = new Date();
  const monthStart = new Date(today);
  monthStart.setUTCDate(today.getUTCDate() - 29);
  const start = validDate(params.inicio) ? params.inicio! : monthStart.toISOString().slice(0, 10);
  const end = validDate(params.fim) ? params.fim! : today.toISOString().slice(0, 10);
  if (start > end) return { start, end, invalidPeriod: true, metrics: [] as Metric[] };

  const client = await createSupabaseServerClient();
  const result = dataOrThrow(await client.rpc("analytics_report", { start_day: start, end_day: end, target_restaurant: restaurantId ?? null }));
  if (!Array.isArray(result)) throw new Error("O relatório retornou um formato inválido.");
  const metrics = result as Metric[];
  return { start, end, invalidPeriod: false, metrics };
}

export type AnalyticsReport = Awaited<ReturnType<typeof getAnalytics>>;
