import Link from "next/link";
import { PageHeader, Panel } from "@/components/admin";
import { getCatalog } from "@/lib/admin/restaurant-data";

export default async function WorkspacePage({ params }: { params: Promise<{ restaurantId: string }> }) {
  const { restaurantId } = await params;
  const { units, menus, products } = await getCatalog(restaurantId);
  const cards = [
    { label: "Unidades autorizadas", value: units.length, href: "unidades" },
    { label: "Cardápios", value: menus.length, href: "cardapios" },
    { label: "Produtos", value: products.length, href: "produtos" },
  ];
  return <><PageHeader title="Visão geral" description="Gerencie o conteúdo e os cardápios do restaurante." />
    <div className="grid gap-4 sm:grid-cols-3">{cards.map((card) => <Panel key={card.label} title={card.label}><p className="text-3xl font-semibold">{card.value}</p><Link className="underline" href={`/admin/${restaurantId}/${card.href}`}>Gerenciar</Link></Panel>)}</div>
  </>;
}
