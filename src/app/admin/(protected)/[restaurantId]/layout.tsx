import type { ReactNode } from "react";
import Link from "next/link";
import { AdminShell, SubmitButton } from "@/components/admin";
import { getWorkspace } from "@/lib/admin/restaurant-data";
import { signOut } from "@/lib/auth/actions";

export const metadata = { robots: { index: false } };

export default async function RestaurantAdminLayout({ children, params }: { children: ReactNode; params: Promise<{ restaurantId: string }> }) {
  const { restaurantId } = await params;
  const { actor, restaurant } = await getWorkspace(restaurantId);
  const base = `/admin/${restaurantId}`;
  const nav = [
    { label: "Visão geral", href: base }, { label: "Perfil e aparência", href: `${base}/perfil` },
    { label: "Unidades", href: `${base}/unidades` }, { label: "Cardápios", href: `${base}/cardapios` },
    { label: "Produtos", href: `${base}/produtos` },
    { label: "Analytics", href: `${base}/analytics` },
  ];
  if (actor.role === "super_admin") nav.unshift({ label: "Voltar ao super admin", href: `/super-admin/restaurantes/${restaurantId}` });

  return <AdminShell role="admin" userLabel={actor.email ?? "Administrador"} nav={nav}
    context={<div><strong>{restaurant.name}</strong><p className="text-xs"><Link href={`/${restaurant.slug}`} className="underline">Página pública</Link></p></div>}
    accountActions={<form action={signOut}><SubmitButton>Sair</SubmitButton></form>}>
    {children}
  </AdminShell>;
}
