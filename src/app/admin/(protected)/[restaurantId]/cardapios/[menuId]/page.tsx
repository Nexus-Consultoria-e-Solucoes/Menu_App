import Link from "next/link";
import { Field, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { WeekHours } from "@/components/admin/week-hours";
import { categoryLabel } from "@/lib/admin/category-labels";
import { getMenuEditor, getWorkspace } from "@/lib/admin/restaurant-data";
import { addMenuHour, removeMenuHour, saveCategory, saveHighlights, saveMenu } from "@/lib/admin/restaurant-actions";

export default async function MenuEditorPage({ params, searchParams }: { params: Promise<{ restaurantId: string; menuId: string }>; searchParams: AdminSearch }) {
  const { restaurantId, menuId } = await params;
  const [{ actor }, editor, feedback] = await Promise.all([getWorkspace(restaurantId), getMenuEditor(restaurantId, menuId), searchParams]);
  const { menu, hours, categories: allCategories, categoryProducts, products, menuProducts } = editor;
  const highlights = allCategories.find(category => category.is_highlight);
  const categories = allCategories.filter(category => !category.is_highlight);
  const highlighted = categoryProducts.filter(row => row.category_id === highlights?.id);
  const options = products.filter(product => menuProducts.some(row => row.product_id === product.id));
  const canEdit = actor.manageSharedContent;
  const base = `/admin/${restaurantId}`;
  return <>
    <PageHeader title={menu.name} actions={<Link className="underline" href={`${base}/cardapios`}>Todos os cardápios</Link>} />
    <FormFeedback params={feedback} />
    <Panel title="Informações do cardápio">
      <form action={saveMenu.bind(null, restaurantId, menuId)} className="grid gap-4">
        <fieldset disabled={!canEdit} className="grid gap-4 sm:grid-cols-2">
          <Field label="Nome"><input name="name" required defaultValue={menu.name} /></Field>
          <Field label="Slug"><input name="slug" required defaultValue={menu.slug} /></Field>
          <Field label="Descrição"><textarea name="description" rows={3} defaultValue={menu.description ?? ""} /></Field>
          <Field label="Publicação"><select name="publication_status" defaultValue={menu.publication_status}><option value="draft">Rascunho</option><option value="published">Publicado</option></select></Field>
        </fieldset>
        {canEdit && <div><SubmitButton>Salvar cardápio</SubmitButton></div>}
      </form>
    </Panel>
    <Panel title="Destaques">
      <p className="text-sm">Selecione os produtos e sua ordem de exibição. A publicação exige pelo menos um destaque publicado.</p>
      {options.length === 0 ? <p>Associe produtos ao cardápio para configurar seus destaques.</p> :
        <form action={saveHighlights.bind(null, restaurantId, menuId)} className="grid gap-3">
          <fieldset disabled={!canEdit} className="grid gap-2">
            {options.map((product, index) => {
              const selected = highlighted.find(row => row.product_id === product.id);
              return <div key={product.id} className="flex items-center justify-between gap-3 rounded-lg border border-gray-200 p-3">
                <label className="flex items-center gap-2"><input type="checkbox" name="highlight" value={product.id} defaultChecked={Boolean(selected)} />{product.name}{product.publication_status === "draft" && " (Rascunho)"}</label>
                <label className="flex items-center gap-2">Ordem <input className="w-20" name={`order_${product.id}`} type="number" min={0} required defaultValue={selected?.sort_order ?? highlighted.length + index} /></label>
              </div>;
            })}
          </fieldset>
          {canEdit && <div><SubmitButton>Salvar destaques</SubmitButton></div>}
        </form>}
    </Panel>
    <Panel title="Horários do cardápio">
      {!hours.length && <p className="text-sm">Disponível em todos os horários.</p>}
      <WeekHours hours={hours} canEdit={canEdit} add={addMenuHour.bind(null, restaurantId, menuId)} remove={removeMenuHour.bind(null, restaurantId, menuId)} />
    </Panel>
    <Panel title="Categorias">
      {!categories.length && <p>Este cardápio ainda não possui categorias.</p>}
      {categories.map((category) => <details key={category.id} className="rounded-lg border border-gray-200 p-4">
        <summary className="cursor-pointer font-medium">{categoryLabel(category, categories)} · {categoryProducts.filter((row) => row.category_id === category.id).length} produtos</summary>
        <div className="mt-4 grid gap-3">
          {canEdit && <form className="grid gap-3 sm:grid-cols-2" action={saveCategory.bind(null, restaurantId, menuId, category.id)}>
            <Field label="Nome"><input name="name" defaultValue={category.name} required /></Field>
            <Field label="Slug"><input name="slug" defaultValue={category.slug} required /></Field>
            <Field label="Categoria superior"><select name="parent_id" defaultValue={category.parent_id ?? ""}><option value="">Nenhuma</option>{categories.filter((item) => item.id !== category.id).map((item) => <option key={item.id} value={item.id}>{categoryLabel(item, categories)}</option>)}</select></Field>
            <Field label="Ordem"><input name="sort_order" type="number" min={0} defaultValue={category.sort_order} required /></Field>
            <div><SubmitButton>Salvar categoria</SubmitButton></div>
          </form>}
          <ul className="grid gap-2 text-sm">{categoryProducts.filter((row) => row.category_id === category.id).map((row) => <li key={row.product_id}><Link href={`${base}/produtos/${row.product_id}`} className="underline">{products.find((item) => item.id === row.product_id)?.name}</Link></li>)}</ul>
        </div>
      </details>)}
      {canEdit && <form action={saveCategory.bind(null, restaurantId, menuId, null)} className="grid gap-3 border-t border-gray-200 pt-4 sm:grid-cols-2">
        <h3 className="font-semibold sm:col-span-2">Nova categoria</h3>
        <Field label="Nome"><input name="name" required /></Field><Field label="Slug"><input name="slug" required /></Field>
        <Field label="Categoria superior"><select name="parent_id"><option value="">Nenhuma</option>{categories.map((item) => <option key={item.id} value={item.id}>{categoryLabel(item, categories)}</option>)}</select></Field>
        <Field label="Ordem"><input name="sort_order" type="number" min={0} defaultValue={0} required /></Field>
        <div><SubmitButton>Adicionar categoria</SubmitButton></div>
      </form>}
    </Panel>
  </>;
}
