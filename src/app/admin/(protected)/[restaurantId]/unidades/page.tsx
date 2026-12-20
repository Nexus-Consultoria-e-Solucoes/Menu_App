import Link from "next/link";
import { DataTable, PageHeader, Panel } from "@/components/admin";
import { statusLabel } from "@/lib/admin/data";
import { getWorkspace } from "@/lib/admin/restaurant-data";

export default async function UnitsPage({ params }: { params: Promise<{ restaurantId: string }> }) {
  const { restaurantId } = await params;
  const { units } = await getWorkspace(restaurantId);
  return <><PageHeader title="Unidades" description="Configure os perfis, horários e cardápios das unidades autorizadas." />
    <Panel><DataTable caption="Unidades" columns={["Unidade", "Cidade", "Situação", "Ações"]} rows={units.map((unit) => ({
      id: unit.id, search: `${unit.name} ${unit.city ?? ""}`, cells: [unit.name, unit.city ?? "", statusLabel[unit.status], <Link key={unit.id} className="underline" href={`/admin/${restaurantId}/unidades/${unit.id}`}>Gerenciar</Link>],
    }))} /></Panel>
  </>;
}
