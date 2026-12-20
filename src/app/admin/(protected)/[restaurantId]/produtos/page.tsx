import Link from "next/link";
import { DataTable, Field, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { getCatalog, getWorkspace } from "@/lib/admin/restaurant-data";
import { createProduct } from "@/lib/admin/restaurant-actions";

export default async function ProductsPage({ params, searchParams }: { params: Promise<{ restaurantId: string }>; searchParams: AdminSearch }) {
  const { restaurantId } = await params;
  const [{ actor }, { products }, feedback] = await Promise.all([getWorkspace(restaurantId), getCatalog(restaurantId), searchParams]);
  return <>
    <PageHeader title="Produtos" description="Catálogo compartilhado da marca." /><FormFeedback params={feedback} />
    <Panel><DataTable caption="Produtos" columns={["Nome", "Publicação", "Preços", "Ações"]} rows={products.map((product) => ({ id: product.id, search: `${product.name} ${product.description}`, cells: [product.name, product.publication_status === "published" ? "Publicado" : "Rascunho", product.has_prices ? "Informados" : "Omitidos", <Link key={product.id} className="underline" href={`/admin/${restaurantId}/produtos/${product.id}`}>Detalhes</Link>] }))} /></Panel>
    {actor.manageSharedContent && <Panel title="Novo produto"><form action={createProduct.bind(null, restaurantId)} className="grid gap-4 sm:grid-cols-2">
      <Field label="Nome"><input name="name" required /></Field><Field label="Slug"><input name="slug" required /></Field>
      <Field label="Descrição"><textarea name="description" rows={3} /></Field><div className="self-end"><SubmitButton>Criar rascunho</SubmitButton></div>
    </form></Panel>}
  </>;
}
