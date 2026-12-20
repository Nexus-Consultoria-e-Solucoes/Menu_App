import Link from "next/link";
import { DataTable, Field, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { getRestaurants, statusLabel } from "@/lib/admin/data";
import { createRestaurant } from "@/lib/admin/super-actions";

export default async function RestaurantsPage({ searchParams }: { searchParams: AdminSearch }) {
  const [restaurants, message] = await Promise.all([getRestaurants(), searchParams]);
  return (
    <>
      <PageHeader title="Restaurantes" description="Marcas cadastradas na plataforma." />
      <FormFeedback params={message} />
      <Panel title="Restaurantes cadastrados">
        <DataTable caption="Restaurantes" columns={["Marca", "Endereço", "Situação", "Ações"]} rows={restaurants.map((brand) => ({
          id: brand.id, search: `${brand.name} ${brand.slug} ${statusLabel[brand.status]}`,
          cells: [brand.name, `/${brand.slug}`, statusLabel[brand.status], <Link key={brand.id} className="underline" href={`/super-admin/restaurantes/${brand.id}`}>Gerenciar</Link>],
        }))} />
      </Panel>
      <Panel title="Cadastrar restaurante">
        <form action={createRestaurant} className="grid gap-4 sm:grid-cols-2">
          <Field label="Nome"><input name="name" required /></Field>
          <Field label="Slug público" hint="Letras minúsculas, números e hífens."><input name="slug" required pattern="[a-z0-9]+(-[a-z0-9]+)*" /></Field>
          <Field label="Descrição"><textarea name="description" rows={3} /></Field>
          <Field label="Situação"><select name="status" defaultValue="inactive"><option value="inactive">Inativo</option><option value="active">Ativo</option></select></Field>
          <div><SubmitButton>Cadastrar restaurante</SubmitButton></div>
        </form>
      </Panel>
    </>
  );
}
