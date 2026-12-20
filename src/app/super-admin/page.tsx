import Link from "next/link";
import { PageHeader, Panel } from "@/components/admin";
import { getSuperOverview } from "@/lib/admin/data";

export default async function SuperAdminPage() {
  const overview = await getSuperOverview();
  return (
    <>
      <PageHeader title="Visão geral" description="Gerencie os estabelecimentos e suas funcionalidades." />
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {[["Marcas", overview.brands], ["Marcas ativas", overview.active], ["Unidades", overview.units], ["Produtos", overview.products]].map(([label, count]) => (
          <Panel key={label} title={String(label)}><p className="text-3xl font-semibold tabular-nums">{count}</p></Panel>
        ))}
      </div>
      <Panel title="Estabelecimentos">
        <p>Cadastre marcas, unidades, administradores e funcionalidades.</p>
        <Link className="underline" href="/super-admin/restaurantes">Gerenciar restaurantes</Link>
      </Panel>
    </>
  );
}
