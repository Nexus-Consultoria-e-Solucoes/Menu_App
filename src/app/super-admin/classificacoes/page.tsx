import { Field, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { getTaxonomies } from "@/lib/admin/data";
import { saveTaxonomy } from "@/lib/admin/super-actions";

type Taxonomy = { id: string; name: string; slug: string; active: boolean };

function List({ title, kind, values }: { title: string; kind: "cuisine_types" | "dietary_characteristics"; values: Taxonomy[] }) {
  return (
    <Panel title={title}>
      {values.map((item) => <form className="grid items-end gap-3 border-b border-gray-200 py-3 sm:grid-cols-4" action={saveTaxonomy.bind(null, kind, item.id)} key={item.id}>
        <Field label="Nome"><input name="name" required defaultValue={item.name} /></Field>
        <Field label="Slug"><input name="slug" required defaultValue={item.slug} /></Field>
        <Field label="Situação"><select name="active" defaultValue={String(item.active)}><option value="true">Ativa</option><option value="false">Inativa</option></select></Field>
        <SubmitButton>Salvar</SubmitButton>
      </form>)}
      <form action={saveTaxonomy.bind(null, kind, null)} className="mt-5 grid items-end gap-3 sm:grid-cols-4">
        <Field label="Novo nome"><input name="name" required /></Field>
        <Field label="Slug"><input name="slug" required /></Field>
        <input type="hidden" name="active" value="true" />
        <div><SubmitButton>Adicionar</SubmitButton></div>
      </form>
    </Panel>
  );
}

export default async function TaxonomyPage({ searchParams }: { searchParams: AdminSearch }) {
  const [{ cuisines, dietary }, feedback] = await Promise.all([getTaxonomies(), searchParams]);
  return <><PageHeader title="Classificações" description="Defina os tipos de cozinha e características alimentares dos cardápios." /><FormFeedback params={feedback} /><List title="Tipos de cozinha" kind="cuisine_types" values={cuisines} /><List title="Características alimentares" kind="dietary_characteristics" values={dietary} /></>;
}
