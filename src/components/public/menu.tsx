import { getActor } from "@/lib/auth/access";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { getUnitMenus, type MenuContext, type PublicProduct, type PublicCategory } from "@/lib/public-menu";
import { menuSchema, type Search } from "@/lib/menu/pages";
import { paletteStyle } from "@/lib/theme/palettes";
import { typographyStyle } from "@/lib/theme/typography";
import { unitPath } from "@/lib/public-profile";
import { formatPrice } from "@/lib/menu/pricing";
import { market, publicCopy } from "@/lib/localization/pt-BR";
import { MenuFeed } from "./menu-feed";
import styles from "./feed.module.css";

type CatalogProps = { context: MenuContext; categories: PublicCategory[]; category?: PublicCategory; products: PublicProduct[]; search: Search; product?: PublicProduct };
const value = (input: string | string[] | undefined) => (Array.isArray(input) ? input[0] : input)?.trim() ?? "";

export async function MenuCatalog({ context, categories, category, products, search, product }: CatalogProps) {
  const { profile: { brand, unit, palette }, menu } = context;
  const visibleProducts = product ? products : products.filter(item => item.availability !== "unavailable_hidden");
  const [actor, menus] = await Promise.all([getActor(), getUnitMenus(context.profile)]);
  let liked: string[] = [];
  if (actor?.hasCustomerProfile) {
    const client = await createSupabaseServerClient();
    const result = await client.from("product_likes").select("product_id").eq("restaurant_id", brand.id).eq("user_id", actor.id);
    if (result.error) throw new Error(result.error.message);
    liked = result.data.map(row => row.product_id);
  }
  return <main className={styles.page} style={{ ...paletteStyle(palette), ...typographyStyle(brand.theme.typography) }}>
    <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(menuSchema({ context, category, product })).replace(/</g, "\\u003c") }} />
    <MenuFeed restaurantId={brand.id} unitId={unit!.id} menuId={menu.id} menuHref={menu.href} menuName={menu.name} brandName={brand.name}
      brandHref={`/${brand.slug}`} unitName={unit!.name} unitHref={unitPath(brand, unit!)} logo={brand.logo_path ? `/media/brand-logo/${brand.id}` : null}
      outsideHours={!menu.availableNow} otherMenus={menus.filter(item => item.availableNow && item.id !== menu.id).map(item => ({ href: item.href, name: item.name }))}
      categories={categories} products={visibleProducts} initialCategory={category?.id ?? null} query={value(search.q)} dietary={value(search.alimentar)}
      all={value(search.todos) === "1"} likedIds={liked} authenticated={Boolean(actor?.hasCustomerProfile)} direct={Boolean(product)} />
    <noscript>
      <style>{`.${styles.page}{height:auto;overflow:visible}.${styles.feed}{min-height:70vh}.${styles.card}{min-height:70vh}`}</style>
      <section className={styles.fallback}><h2>{product ? "Informações do produto" : "Produtos do cardápio"}</h2>
        {visibleProducts.map(item => <article key={item.id}>
          <h3><a href={item.href}>{item.name}</a></h3><p>{item.description}</p>
          {item.availability !== "available" && <p>{publicCopy.menu.unavailable}</p>}
          {item.price !== null && <p>{formatPrice(item.price, market.locale, market.currency)}</p>}
          {item.dietary.length > 0 && <p>{item.dietary.map(tag => tag.name).join(" · ")}</p>}
          <ul>{item.variants.map(variant => <li key={variant.id}>{variant.name}{variant.price !== null && ` · ${formatPrice(variant.price, market.locale, market.currency)}`}</li>)}</ul>
          <ul>{item.media.map((media, index) => <li key={media.id}><a href={media.url}>{media.type === "photo" ? "Foto" : "Vídeo"} {index + 1}</a></li>)}</ul>
        </article>)}
      </section>
    </noscript>
  </main>;
}

export function ProductDetail({ context, product }: { context: MenuContext; product: PublicProduct }) {
  return <MenuCatalog context={context} categories={[]} products={[product]} product={product} search={{}} />;
}
