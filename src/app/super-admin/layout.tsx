import type { ReactNode } from "react";
import { AdminShell, SubmitButton } from "@/components/admin";
import { requireSuperAdmin } from "@/lib/auth/access";
import { signOut } from "@/lib/auth/actions";

export const metadata = { robots: { index: false } };

export default async function SuperAdminLayout({ children }: { children: ReactNode }) {
  const actor = await requireSuperAdmin();
  return (
    <AdminShell role="super-admin" userLabel={actor.email ?? "Super admin"} nav={[
      { label: "Visão geral", href: "/super-admin" },
      { label: "Restaurantes", href: "/super-admin/restaurantes" },
      { label: "Classificações", href: "/super-admin/classificacoes" },
      { label: "Configurações", href: "/super-admin/configuracoes" },
      { label: "Analytics", href: "/super-admin/analytics" },
    ]} accountActions={<form action={signOut}><SubmitButton>Sair</SubmitButton></form>}>
      {children}
    </AdminShell>
  );
}
