import Link from "next/link";
import { Field, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { WeekHours } from "@/components/admin/week-hours";
import { categoryLabel } from "@/lib/admin/category-labels";
import { getMenuEditor, getWorkspace } from "@/lib/admin/restaurant-data";
import { addMenuHour, addProductCategory, removeMenuHour, removeProductCategory, saveCategory, saveContextPrice, saveHighlights, saveMenu, setProductAvailability } from "@/lib/admin/restaurant-actions";

type Price = { product_id: string; unit_id: string | null; variant_id: string | null; amount_minor: number };

function priceInput(prices: Price[], productId: string, variantId: string | null, unitId: string | null = null) {
  const row = prices.find(price => price.product_id === productId && price.variant_id === variantId && price.unit_id === unitId);
  return row ? (row.amount_minor / 100).toFixed(2) : "";
}

export default async function MenuEditorPage({ params, searchParams }: { params: Promise<{ restaurantId: string; menuId: string }>; searchParams: AdminSearch }) {
  const { restaurantId, menuId } = await params;
  const [{ actor }, editor, feedback] = await Promise.all([getWorkspace(restaurantId), getMenuEditor(restaurantId, menuId), searchParams]);
  const { menu, hours, categories: allCategories, categoryProducts, products, menuProducts, units, assignments, prices, availability } = editor;
  const highlights = allCategories.find(category => category.is_highlight);
  const categories = allCategories.filter(category => !category.is_highlight);
  const highlighted = categoryProducts.filter(row => row.category_id === highlights?.id);
  const rootCategories = categories.filter(category => !category.parent_id);
  const options = products.filter(product => menuProducts.some(row => row.product_id === product.id));
  const canEdit = actor.manageSharedContent;
  const editableUnits = units.filter(unit => assignments.some(row => row.unit_id === unit.id && row.menu_id === menuId && row.enabled) && (actor.role === "super_admin" || actor.unitIds.includes(unit.id)));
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
      {options.some(product => highlighted.some(row => row.product_id === product.id) && !categoryProducts.some(row => row.product_id === product.id && row.category_id !== highlights?.id)) && <p className="text-sm">Desmarcar um produto que está apenas em Destaques também remove suas configurações de preço e disponibilidade neste cardápio.</p>}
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
    <Panel title="Categorias e produtos">
      <p className="text-sm">Ao retirar um produto de todas as categorias, incluindo Destaques, seus preços específicos e sua disponibilidade neste cardápio serão removidos.</p>
      {!categories.length && <p>Este cardápio ainda não possui categorias.</p>}
      {categories.map((category) => <details key={category.id} className="rounded-lg border border-gray-200 p-4">
        <summary className="cursor-pointer font-medium">{categoryLabel(category, categories)} · {categoryProducts.filter((row) => row.category_id === category.id).length} produtos</summary>
        <div className="mt-4 grid gap-3">
          {canEdit && <form className="grid gap-3 sm:grid-cols-2" action={saveCategory.bind(null, restaurantId, menuId, category.id)}>
            <Field label="Nome"><input name="name" defaultValue={category.name} required /></Field>
            <Field label="Slug"><input name="slug" defaultValue={category.slug} required /></Field>
            <Field label="Categoria superior"><select name="parent_id" defaultValue={category.parent_id ?? ""}><option value="">Nenhuma</option>{!categories.some(item => item.parent_id === category.id) && rootCategories.filter(item => item.id !== category.id).map(item => <option key={item.id} value={item.id}>{item.name}</option>)}</select></Field>
            <Field label="Ordem"><input name="sort_order" type="number" min={0} defaultValue={category.sort_order} required /></Field>
            <div><SubmitButton>Salvar categoria</SubmitButton></div>
          </form>}
          <ul className="grid gap-2 text-sm">{categoryProducts.filter((row) => row.category_id === category.id).map((row) => <li key={row.product_id} className="flex flex-wrap items-center justify-between gap-2"><Link href={`${base}/produtos/${row.product_id}`} className="underline">{products.find((item) => item.id === row.product_id)?.name}</Link>{canEdit && <form action={removeProductCategory.bind(null, restaurantId, menuId, category.id, row.product_id)}><button type="submit" className="underline">{categoryProducts.some(link => link.product_id === row.product_id && link.category_id !== category.id) ? "Remover da categoria" : "Retirar do cardápio"}</button></form>}</li>)}</ul>
          {canEdit && products.some(product => !categoryProducts.some(row => row.category_id === category.id && row.product_id === product.id)) &&
            <form action={addProductCategory.bind(null, restaurantId, menuId, category.id)} className="grid items-end gap-3 sm:grid-cols-2">
              <Field label="Adicionar produto"><select name="product_id" required defaultValue=""><option value="" disabled>Selecione um produto</option>{products.filter(product => !categoryProducts.some(row => row.category_id === category.id && row.product_id === product.id)).map(product => <option key={product.id} value={product.id}>{product.name}{product.publication_status === "draft" && " (Rascunho)"}</option>)}</select></Field>
              <div><SubmitButton>Adicionar à categoria</SubmitButton></div>
            </form>}
        </div>
      </details>)}
      {canEdit && <form action={saveCategory.bind(null, restaurantId, menuId, null)} className="grid gap-3 border-t border-gray-200 pt-4 sm:grid-cols-2">
        <h3 className="font-semibold sm:col-span-2">Nova categoria</h3>
        <Field label="Nome"><input name="name" required /></Field><Field label="Slug"><input name="slug" required /></Field>
        <Field label="Categoria superior"><select name="parent_id"><option value="">Nenhuma</option>{rootCategories.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}</select></Field>
        <Field label="Ordem"><input name="sort_order" type="number" min={0} defaultValue={0} required /></Field>
        <div><SubmitButton>Adicionar categoria</SubmitButton></div>
      </form>}
    </Panel>
    {(canEdit || editableUnits.length > 0) && <Panel title="Preços e disponibilidade dos produtos">
      <p className="text-sm">Os preços sobrescritos são opcionais. Um campo vazio utiliza o preço herdado.</p>
      {!options.length && <p>Adicione produtos às categorias para configurar os preços e a disponibilidade.</p>}
      {options.map(product => {
        const variants = menuProducts.find(row => row.product_id === product.id)?.product.variants ?? [];
        const priceTargets = [{ id: null, name: "Produto" }, ...[...variants].sort((a, b) => a.sort_order - b.sort_order)];
        return <details key={product.id} className="rounded-lg border border-gray-200 p-4">
          <summary className="cursor-pointer font-semibold">{product.name}{product.publication_status === "draft" && " (Rascunho)"}</summary>
          <div className="mt-4 grid gap-4">
            {canEdit && product.has_prices && <div className="grid gap-3">
              <h3 className="font-medium">Preço do cardápio</h3>
              {priceTargets.map(target => <ContextPriceForm key={target.id ?? "base"} restaurantId={restaurantId} productId={product.id} menuId={menuId} unitId={null} variantId={target.id} label={target.name} value={priceInput(prices, product.id, target.id)} />)}
            </div>}
            {!product.has_prices && <p className="text-sm">Produto sem preços informados.</p>}
            {editableUnits.map(unit => <div className="grid gap-3 border-t border-gray-200 pt-4" key={unit.id}>
              <h3 className="font-medium">{unit.name}</h3>
              <form action={setProductAvailability.bind(null, restaurantId, menuId, product.id, unit.id)} className="grid items-end gap-3 sm:grid-cols-2">
                <Field label="Disponibilidade"><select name="availability" defaultValue={availability.find(row => row.product_id === product.id && row.unit_id === unit.id)?.availability ?? "available"}><option value="available">Disponível</option><option value="unavailable_visible">Indisponível, manter visível</option><option value="unavailable_hidden">Indisponível, ocultar</option></select></Field>
                <div><SubmitButton>Salvar disponibilidade</SubmitButton></div>
              </form>
              {product.has_prices && priceTargets.map(target => <ContextPriceForm key={target.id ?? "base"} restaurantId={restaurantId} productId={product.id} menuId={menuId} unitId={unit.id} variantId={target.id} label={target.name} value={priceInput(prices, product.id, target.id, unit.id)} />)}
            </div>)}
          </div>
        </details>;
      })}
    </Panel>}
  </>;
}

function ContextPriceForm({ restaurantId, productId, menuId, unitId, variantId, label, value }: { restaurantId: string; productId: string; menuId: string; unitId: string | null; variantId: string | null; label: string; value: string }) {
  return <form action={saveContextPrice.bind(null, restaurantId, menuId, productId, unitId, variantId)} className="grid items-end gap-3 sm:grid-cols-2">
    <Field label={`${label} (R$)`}><input name="price" inputMode="decimal" defaultValue={value} placeholder="Herdado" /></Field>
    <div><SubmitButton>Salvar preço</SubmitButton></div>
  </form>;
}
