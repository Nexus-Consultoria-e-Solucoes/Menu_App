import "server-only";

import { redirect } from "next/navigation";
import { createSupabaseServerClient } from "@/lib/supabase/server";

export type AppRole = "customer" | "admin" | "super_admin";

export type Actor = {
  id: string;
  email: string | null;
  role: AppRole;
  restaurantId: string | null;
  manageSharedContent: boolean;
  unitIds: string[];
  hasCustomerProfile: boolean;
};

export async function getActor(): Promise<Actor | null> {
  const client = await createSupabaseServerClient();
  const { data, error } = await client.auth.getClaims();
  if (error || !data?.claims?.sub) return null;

  const { sub, email } = data.claims;
  const [profile, customer] = await Promise.all([
    client.from("profiles").select("role").eq("id", sub).maybeSingle(),
    client.from("customer_profiles").select("user_id").eq("user_id", sub).maybeSingle(),
  ]);
  if (profile.error || customer.error || !profile.data) return null;

  const role = profile.data.role as AppRole;
  if (!["customer", "admin", "super_admin"].includes(role)) return null;

  const actor: Actor = {
    id: sub,
    email: typeof email === "string" ? email : null,
    role,
    restaurantId: null,
    manageSharedContent: role === "super_admin",
    unitIds: [],
    hasCustomerProfile: Boolean(customer.data),
  };

  if (role === "admin") {
    const [membership, units] = await Promise.all([
      client.from("restaurant_admins").select("restaurant_id,manage_shared_content").eq("user_id", sub).maybeSingle(),
      client.from("restaurant_admin_units").select("unit_id").eq("user_id", sub),
    ]);

    if (membership.error || units.error || !membership.data) return null;
    actor.restaurantId = membership.data.restaurant_id;
    actor.manageSharedContent = membership.data.manage_shared_content;
    actor.unitIds = (units.data ?? []).map(({ unit_id }) => unit_id);
  }

  return actor;
}

export function roleHome(actor: Actor) {
  if (actor.role === "super_admin") return "/super-admin";
  if (actor.role === "admin") return "/admin";
  return "/conta";
}

export async function requireActor(roles?: AppRole[]) {
  const actor = await getActor();
  if (!actor) redirect(roles?.every((role) => role !== "customer") ? "/admin/login" : "/login");
  if (roles && !roles.includes(actor.role)) redirect(roleHome(actor));
  return actor;
}

export async function ensureCustomerProfile() {
  const client = await createSupabaseServerClient();
  const { error } = await client.rpc("ensure_customer_profile");
  if (error) throw new Error("Não foi possível iniciar o perfil de cliente.");
}

export async function requireSuperAdmin() {
  return requireActor(["super_admin"]);
}

export async function requireRestaurantScope(restaurantId: string, options: { shared?: boolean; unitId?: string } = {}) {
  const actor = await requireActor(["admin", "super_admin"]);
  if (actor.role === "super_admin") return actor;

  if (actor.restaurantId !== restaurantId || (options.shared && !actor.manageSharedContent)
    || (options.unitId && !actor.unitIds.includes(options.unitId))) {
    redirect("/admin");
  }

  return actor;
}
