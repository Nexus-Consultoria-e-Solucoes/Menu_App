import Link from "next/link";
import { DataTable, Field, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { getCatalog, getWorkspace } from "@/lib/admin/restaurant-data";
import { createMenu } from "@/lib/admin/restaurant-actions";

export default async function MenusPage({ params, searchParams }: { params: Promise<{ restaurantId: string }>; searchParams: AdminSearch }) {
  const { restaurantId } = await params;
  const [{ actor }, { menus }, feedback] = await Promise.all([getWorkspace(restaurantId), getCatalog(restaurantId), searchParams]);
  return <><PageHeader title="Cardápios" description="Cardápios compartilhados entre as unidades." /><FormFeedback params={feedback} />
    <Panel><DataTable caption="Cardápios" columns={["Nome", "Situação", "Ações"]} rows={menus.map((menu) => ({ id: menu.id, search: menu.name, cells: [menu.name, menu.publication_status === "published" ? "Publicado" : "Rascunho", <Link key={menu.id} className="underline" href={`/admin/${restaurantId}/cardapios/${menu.id}`}>Detalhes</Link>] }))} /></Panel>
    {actor.manageSharedContent && <Panel title="Novo cardápio"><form action={createMenu.bind(null, restaurantId)} className="grid gap-4 sm:grid-cols-2">
      <Field label="Nome"><input name="name" required /></Field><Field label="Slug"><input name="slug" required /></Field><Field label="Descrição"><textarea name="description" rows={3} /></Field><div className="self-end"><SubmitButton>Criar cardápio</SubmitButton></div>
    </form></Panel>}
  </>;
}
