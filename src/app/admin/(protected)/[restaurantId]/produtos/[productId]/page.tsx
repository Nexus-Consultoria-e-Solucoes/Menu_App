import Image from "next/image";
import Link from "next/link";
import { Field, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { MediaUpload } from "@/components/admin/media-upload";
import { categoryLabel } from "@/lib/admin/category-labels";
import { registerProductMedia, removeProductMedia, setProductCover } from "@/lib/admin/media-actions";
import { addProductCategory, moderateComment, removeProductCategory, saveContextPrice, saveProduct, saveProductDietary, saveVariant, setProductAvailability, setProductPricing } from "@/lib/admin/restaurant-actions";
import { getProductEditor, getWorkspace } from "@/lib/admin/restaurant-data";
import { createSupabaseServerClient } from "@/lib/supabase/server";

type Price = { unit_id: string | null; menu_id: string | null; variant_id: string | null; amount_minor: number };

function priceInput(prices: Price[], variantId: string | null, menuId: string | null = null, unitId: string | null = null) {
  const row = prices.find((price) => price.variant_id === variantId && price.menu_id === menuId && price.unit_id === unitId);
  return row ? (row.amount_minor / 100).toFixed(2) : "";
}

export default async function ProductEditorPage({ params, searchParams }: { params: Promise<{ restaurantId: string; productId: string }>; searchParams: Promise<Awaited<AdminSearch> & { comentarios?: string }> }) {
  const { restaurantId, productId } = await params;
  const [{ actor }, editor, feedback] = await Promise.all([getWorkspace(restaurantId), getProductEditor(restaurantId, productId), searchParams]);
  const { product, categories, menus, units, assignments, variants, prices, media, categoryLinks, selectedDietary, dietary, availability, limits } = editor;
  const canEdit = actor.manageSharedContent;
  const productMenus = menus.filter((menu) => categoryLinks.some((link) => link.menu_id === menu.id));
  const priceTargets = [{ id: null, name: "Produto" }, ...variants.map((variant) => ({ id: variant.id, name: variant.name }))];
  const photoCount = media.filter((item) => item.media_type === "photo").length;
  const videoCount = media.filter((item) => item.media_type === "video").length;
  const client = await createSupabaseServerClient();
  const { data: previews } = canEdit && media.length ? await client.storage.from("menu-media-originals").createSignedUrls(media.map((row) => row.storage_path), 300) : { data: [] };
  const page = Number(feedback.comentarios ?? "1");
  const commentOffset = Number.isSafeInteger(page) && page > 0 ? (page - 1) * 50 : 0;
  const { data: comments, error: commentsError, count: commentCount } = canEdit ? await client.from("product_comments").select("id,author_name,body,created_at", { count: "exact" }).eq("restaurant_id", restaurantId).eq("product_id", productId).order("created_at", { ascending: false }).order("id").range(commentOffset, commentOffset + 49) : { data: [], error: null, count: 0 };
  if (commentsError) throw new Error(commentsError.message);

  return <>
    <PageHeader title={product.name} description={product.publication_status === "published" ? "Publicado" : "Rascunho"} actions={<Link className="underline" href={`/admin/${restaurantId}/produtos`}>Todos os produtos</Link>} />
    <FormFeedback params={feedback} />
    <Panel title="Informações do produto">
      <form action={saveProduct.bind(null, restaurantId, productId)} className="grid gap-4">
        <fieldset disabled={!canEdit} className="grid gap-4 sm:grid-cols-2">
          <Field label="Nome"><input name="name" defaultValue={product.name} required /></Field>
          <Field label="Slug"><input name="slug" defaultValue={product.slug} required /></Field>
          <Field label="Descrição"><textarea name="description" defaultValue={product.description} rows={4} /></Field>
          <Field label="Publicação" hint="Para publicar, preencha descrição, categoria, mídia de capa e, se informados, todos os preços."><select name="publication_status" defaultValue={product.publication_status}><option value="draft">Rascunho</option><option value="published">Publicado</option></select></Field>
        </fieldset>
        {canEdit && <div><SubmitButton>Salvar produto</SubmitButton></div>}
      </form>
    </Panel>
    <Panel title="Preços da marca">
      <form action={setProductPricing.bind(null, restaurantId, productId)} className="grid gap-4">
        <fieldset disabled={!canEdit} className="grid gap-3">
          <label className="flex items-center gap-2 font-medium"><input type="checkbox" name="has_prices" defaultChecked={product.has_prices} /> Informar preços do produto e de todas as variações</label>
          <p className="text-sm text-gray-600">A escolha vale para toda a marca. Ao desmarcar e salvar, os preços do produto e suas sobrescritas serão removidos.</p>
          <div className="grid gap-3 sm:grid-cols-2"><Field label="Preço base (R$)"><input type="text" inputMode="decimal" name="base_price" defaultValue={priceInput(prices, null)} /></Field>
            {variants.map((variant) => <Field key={variant.id} label={`${variant.name} (R$)`}><input type="text" inputMode="decimal" name={`variant_${variant.id}`} defaultValue={priceInput(prices, variant.id)} /></Field>)}</div>
        </fieldset>
        {canEdit && <div><SubmitButton>Salvar preços</SubmitButton></div>}
      </form>
    </Panel>
    <Panel title="Variações">
      {!variants.length && <p className="text-sm">Nenhuma variação cadastrada.</p>}
      {variants.map((variant) => <form key={variant.id} action={saveVariant.bind(null, restaurantId, productId, variant.id)} className="grid gap-3 border-b border-gray-200 pb-3">
        <fieldset disabled={!canEdit} className="grid items-end gap-3 sm:grid-cols-3"><Field label="Nome"><input name="name" defaultValue={variant.name} required /></Field><Field label="Ordem"><input type="number" name="sort_order" min={0} defaultValue={variant.sort_order} required /></Field>{product.has_prices && <Field label="Preço (R$)"><input name="price" inputMode="decimal" defaultValue={priceInput(prices, variant.id)} required /></Field>}</fieldset>
        {canEdit && <div><SubmitButton>Salvar variação</SubmitButton></div>}
      </form>)}
      {canEdit && <form action={saveVariant.bind(null, restaurantId, productId, null)} className="grid items-end gap-3 sm:grid-cols-3">
        <Field label="Nova variação"><input name="name" placeholder="Ex. Grande" required /></Field><Field label="Ordem"><input type="number" name="sort_order" min={0} defaultValue={0} required /></Field>{product.has_prices && <Field label="Preço (R$)"><input name="price" inputMode="decimal" required /></Field>}<div><SubmitButton>Adicionar variação</SubmitButton></div>
      </form>}
    </Panel>
    <Panel title="Categorias e cardápios">
      {categoryLinks.map((link) => {
        const category = categories.find((item) => item.id === link.category_id);
        if (!category) return null;
        return <div key={link.category_id} className="flex flex-wrap items-center justify-between gap-2 border-b border-gray-200 pb-2 text-sm"><span>{menus.find((menu) => menu.id === link.menu_id)?.name} · {categoryLabel(category, categories)}</span>{canEdit && !category.is_highlight && <form action={removeProductCategory.bind(null, restaurantId, productId, link.category_id)}><button className="underline" type="submit">Remover vínculo</button></form>}</div>;
      })}
      {!categoryLinks.length && <p className="text-sm">Nenhuma categoria associada.</p>}
      {canEdit && <form action={addProductCategory.bind(null, restaurantId, productId)} className="grid items-end gap-3 sm:grid-cols-2">
        <Field label="Adicionar categoria"><select name="category_id" required defaultValue=""><option value="" disabled>Selecione uma categoria</option>{categories.filter((item) => !item.is_highlight && !categoryLinks.some((link) => link.category_id === item.id)).map((category) => <option key={category.id} value={category.id}>{menus.find((menu) => menu.id === category.menu_id)?.name} · {categoryLabel(category, categories)}</option>)}</select></Field><div><SubmitButton>Vincular categoria</SubmitButton></div>
      </form>}
    </Panel>
    <Panel title="Características alimentares">
      <form action={saveProductDietary.bind(null, restaurantId, productId)} className="grid gap-3">
        <fieldset disabled={!canEdit} className="flex flex-wrap gap-4">{dietary.map((item) => <label key={item.id} className="flex items-center gap-2"><input type="checkbox" name="dietary_ids" value={item.id} defaultChecked={selectedDietary.some((entry) => entry.dietary_characteristic_id === item.id)} />{item.name}</label>)}</fieldset>
        {!dietary.length && <p className="text-sm">Nenhuma característica cadastrada.</p>}
        {canEdit && <div><SubmitButton>Salvar características</SubmitButton></div>}
      </form>
    </Panel>
    <Panel title="Fotos e vídeos">
      <p className="text-sm">{photoCount} de {limits.max_photos_per_product} fotos · {videoCount} de {limits.max_videos_per_product} vídeos</p>
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">{media.map((item) => {
        const preview = previews?.find((entry) => entry.path === item.storage_path)?.signedUrl;
        return <div key={item.id} className="grid gap-2 rounded-lg border border-gray-200 p-3">
          {preview && (item.media_type === "photo" ? <Image src={preview} width={400} height={250} unoptimized className="aspect-video w-full rounded-md object-cover" alt={item.alt_text ?? product.name} /> : <video src={preview} className="aspect-video w-full rounded-md" controls preload="metadata" />)}
          <p className="text-sm">{item.media_type === "photo" ? "Foto" : "Vídeo"} · {item.content_type} {item.is_cover && <strong>· Capa</strong>}</p>
          {canEdit && <div className="flex flex-wrap gap-3 text-sm">{!item.is_cover && <form action={setProductCover.bind(null, restaurantId, productId, item.id)}><button type="submit" className="underline">Usar como capa</button></form>}<form action={removeProductMedia.bind(null, restaurantId, productId, item.id)}><button type="submit" className="underline">Remover mídia</button></form></div>}
        </div>;
      })}</div>
      {canEdit && (photoCount < limits.max_photos_per_product || videoCount < limits.max_videos_per_product) && <MediaUpload bucket="menu-media-originals" pathPrefix={`${restaurantId}/${productId}`} maxPhotoBytes={photoCount < limits.max_photos_per_product ? limits.max_photo_bytes : 0} maxVideoBytes={videoCount < limits.max_videos_per_product ? limits.max_video_bytes : undefined} label="Adicionar mídia original" onUploaded={registerProductMedia.bind(null, restaurantId, productId)} />}
    </Panel>
    {canEdit && <Panel title="Comentários do produto">
      {!comments?.length && <p className="text-sm">Nenhum comentário registrado.</p>}
      {comments?.map(comment => <div key={comment.id} className="grid gap-2 border-b border-gray-200 pb-3 text-sm">
        <div className="flex items-center justify-between gap-2"><strong>{comment.author_name}</strong><time dateTime={comment.created_at}>{new Date(comment.created_at).toLocaleDateString("pt-BR")}</time></div>
        <p className="whitespace-pre-wrap break-words">{comment.body}</p>
        <form action={moderateComment.bind(null, restaurantId, productId, comment.id)}><button type="submit" className="underline">Remover comentário</button></form>
      </div>)}
      <div className="flex gap-4 text-sm">
        {commentOffset > 0 && <Link className="underline" href={`?comentarios=${commentOffset / 50}`}>Comentários anteriores</Link>}
        {commentOffset + 50 < (commentCount ?? 0) && <Link className="underline" href={`?comentarios=${commentOffset / 50 + 2}`}>Mais comentários</Link>}
      </div>
    </Panel>}
    <Panel title="Preços e disponibilidade por cardápio e unidade">
      <p className="text-sm">Os preços sobrescritos são opcionais. Um campo vazio utiliza o preço herdado.</p>
      {!productMenus.length && <p>Vincule o produto a uma categoria para configurar os cardápios.</p>}
      {productMenus.map((menu) => <details key={menu.id} className="rounded-lg border border-gray-200 p-4">
        <summary className="cursor-pointer font-semibold">{menu.name}</summary>
        <div className="mt-4 grid gap-4">
          {canEdit && product.has_prices && <div className="grid gap-3"><h3 className="font-medium">Preço do cardápio</h3>{priceTargets.map((target) => <ContextPriceForm key={target.id ?? "base"} restaurantId={restaurantId} productId={productId} menuId={menu.id} unitId={null} variantId={target.id} label={target.name} value={priceInput(prices, target.id, menu.id)} />)}</div>}
          {units.filter((unit) => assignments.some((row) => row.unit_id === unit.id && row.menu_id === menu.id && row.enabled) && (actor.role === "super_admin" || actor.unitIds.includes(unit.id))).map((unit) => <div className="grid gap-3 border-t border-gray-200 pt-4" key={unit.id}>
            <h3 className="font-medium">{unit.name}</h3>
            <form action={setProductAvailability.bind(null, restaurantId, productId)} className="grid items-end gap-3 sm:grid-cols-2">
              <input type="hidden" name="unit_id" value={unit.id} /><input type="hidden" name="menu_id" value={menu.id} />
              <Field label="Disponibilidade"><select name="availability" defaultValue={availability.find((row) => row.unit_id === unit.id && row.menu_id === menu.id)?.availability ?? "available"}><option value="available">Disponível</option><option value="unavailable_visible">Indisponível, manter visível</option><option value="unavailable_hidden">Indisponível, ocultar</option></select></Field><div><SubmitButton>Salvar disponibilidade</SubmitButton></div>
            </form>
            {product.has_prices && priceTargets.map((target) => <ContextPriceForm key={target.id ?? "base"} restaurantId={restaurantId} productId={productId} menuId={menu.id} unitId={unit.id} variantId={target.id} label={target.name} value={priceInput(prices, target.id, menu.id, unit.id)} />)}
          </div>)}
        </div>
      </details>)}
    </Panel>
  </>;
}

function ContextPriceForm({ restaurantId, productId, menuId, unitId, variantId, label, value }: { restaurantId: string; productId: string; menuId: string; unitId: string | null; variantId: string | null; label: string; value: string }) {
  return <form action={saveContextPrice.bind(null, restaurantId, productId)} className="grid items-end gap-3 sm:grid-cols-2">
    <input type="hidden" name="menu_id" value={menuId} /><input type="hidden" name="unit_id" value={unitId ?? ""} /><input type="hidden" name="variant_id" value={variantId ?? ""} />
    <Field label={`${label} (R$)`}><input name="price" inputMode="decimal" defaultValue={value} placeholder="Herdado" /></Field><div><SubmitButton>Salvar preço</SubmitButton></div>
  </form>;
}
