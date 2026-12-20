import { redirect } from "next/navigation";
import { requireActor } from "@/lib/auth/access";

export default async function AdminPage() {
  const actor = await requireActor(["admin", "super_admin"]);
  redirect(actor.role === "super_admin" ? "/super-admin/restaurantes" : `/admin/${actor.restaurantId}`);
}
