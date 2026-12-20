import type { ReactNode } from "react";
import Image from "next/image";
import Link from "next/link";
import { getUnitMenus, type MenuContext, type PublicProduct, type PublicCategory } from "@/lib/public-menu";
import { unitPath } from "@/lib/public-profile";
import { menuSchema, type MenuPageData, type Search } from "@/lib/menu/pages";
import { formatPrice } from "@/lib/menu/pricing";
import { market, publicCopy } from "@/lib/localization/pt-BR";
import { paletteStyle } from "@/lib/theme/palettes";
import { typographyStyle } from "@/lib/theme/typography";
import { Icon } from "./illustrations";
import styles from "./menu.module.css";

async function Frame({ children, ...data }: MenuPageData & { children: ReactNode }) {
  const { context: { profile, menu }, category, product } = data;
  const { brand, unit, palette } = profile;
  const layout = brand.theme.layout;
  const otherMenus = product ? [] : (await getUnitMenus(profile)).filter(m => m.availableNow && m.id !== menu.id);
  return (
    <main className={styles.page} style={{ ...paletteStyle(palette), ...typographyStyle(brand.theme.typography) }}
      data-layout={layout === "gallery" || layout === "text" ? layout : "list"}>
      <script type="application/ld+json" dangerouslySetInnerHTML={{
        __html: JSON.stringify(menuSchema(data)).replace(/</g, "\\u003c"),
      }} />
      <header>
        <div className={styles.wrap}>
          <nav aria-label={publicCopy.navigation}>
            <Link href={`/${brand.slug}`}>
              {brand.logo_path ? <Image src={`/media/brand-logo/${brand.id}`} alt="" unoptimized
                width={40} height={40} className="size-10 rounded-full object-cover" /> : <Icon name="dish" />}
              {brand.name}
            </Link>
            {unit && <><span>/</span><Link href={unitPath(brand, unit)}>{unit.name}</Link></>}
            {(category || product) && <><span>/</span><Link href={menu.href}>{menu.name}</Link></>}
          </nav>
          {!product && <>
            <h1>{category?.name ?? menu.name}</h1>
            {!category && menu.description && <p>{menu.description}</p>}
          </>}
          {otherMenus.length > 0 && (
            <details className={styles.switcher}>
              <summary>{publicCopy.menu.switchMenu}</summary>
              {otherMenus.map(item => <Link key={item.id} href={item.href}>{item.name}</Link>)}
            </details>
          )}
          {!menu.availableNow && <p className={styles.notice}>{publicCopy.menu.outsideHours}</p>}
        </div>
      </header>
      <div className={styles.wrap}>{children}</div>
    </main>
  );
}

function Labels({ product }: { product: PublicProduct }) {
  return <>
    {product.availability !== "available" &&
      <strong className={styles.unavailable}>{publicCopy.menu.unavailable}</strong>}
    {product.dietary.length > 0 &&
      <p className={styles.tags}>{product.dietary.map(tag => tag.name).join(" · ")}</p>}
  </>;
}

function Price({ value }: { value: number | null }) {
  return value === null ? null : <strong className={styles.price}>{formatPrice(value, market.locale, market.currency)}</strong>;
}

function Listing({ product, textual }: { product: PublicProduct; textual: boolean }) {
  const cover = product.media.find(item => item.isCover) ?? product.media[0];
  return (
    <li>
      <Link href={product.href} prefetch={false} className={styles.item}>
        {!textual && cover && (cover.type === "photo" ? <Image unoptimized src={cover.url} alt={cover.alt}
          width={520} height={390} className={styles.photo} /> : <video className={styles.photo} src={cover.url} muted playsInline preload="metadata" aria-label={cover.alt} />)}
        <div>
          <div className={styles.title}>
            <h2>{product.name}</h2><Price value={product.price} />
          </div>
          <p>{product.description}</p>
          <Labels product={product} />
        </div>
      </Link>
    </li>
  );
}

function Categories({ categories, selected, parent = null, suffix }: {
  categories: PublicCategory[]; selected?: string; parent?: string | null; suffix: string;
}) {
  const children = categories.filter(item => item.parent_id === parent);
  if (!children.length) return null;
  return (
    <ul>
      {children.map(item => (
        <li key={item.id}>
          <Link aria-current={selected === item.id ? "page" : undefined} href={item.href + suffix}>
            {item.name}
          </Link>
          <Categories categories={categories} parent={item.id} selected={selected} suffix={suffix} />
        </li>
      ))}
    </ul>
  );
}

const fold = (text: string) => text.normalize("NFD").replace(/\p{M}/gu, "").toLocaleLowerCase("pt-BR");
const valueOf = (input: Search["q"]) => (Array.isArray(input) ? input[0] : input)?.trim() ?? "";

type CatalogProps = {
  context: MenuContext; categories: PublicCategory[]; category?: PublicCategory;
  products: PublicProduct[]; search: Search;
};

export function MenuCatalog({ context, categories, category, products, search }: CatalogProps) {
  const visible = products.filter(item => item.availability !== "unavailable_hidden");
  const tags = new Map(visible.flatMap(item => item.dietary.map(tag => [tag.slug, tag.name] as const)));
  const q = valueOf(search.q);
  const dietary = valueOf(search.alimentar);
  const query = new URLSearchParams();
  if (q) query.set("q", q);
  if (dietary) query.set("alimentar", dietary);
  const suffix = query.size ? `?${query}` : "";
  const selected = new Set<string>();
  function includeBranch(id: string) {
    if (selected.has(id)) return;
    selected.add(id);
    for (const child of categories) if (child.parent_id === id) includeBranch(child.id);
  }
  if (category) includeBranch(category.id);

  const results = visible.filter(item =>
    (!category || item.categoryIds.some(id => selected.has(id))) &&
    (!q || fold(`${item.name} ${item.description}`).includes(fold(q))) &&
    (!dietary || item.dietary.some(tag => tag.slug === dietary))
  );
  const path = category?.href ?? context.menu.href;

  return (
    <Frame context={context} category={category}>
      <form role="search" method="get" action={path} className={styles.filters}>
        <label>{publicCopy.menu.search}
          <input name="q" type="search" defaultValue={q} placeholder={publicCopy.menu.searchPlaceholder} />
        </label>
        {(tags.size > 0 || dietary) && <label>{publicCopy.menu.dietary}
          <select name="alimentar" defaultValue={dietary}>
            <option value="">{publicCopy.menu.allDietary}</option>
            {dietary && !tags.has(dietary) && <option value={dietary}>{dietary}</option>}
            {[...tags].map(([slug, name]) => <option key={slug} value={slug}>{name}</option>)}
          </select>
        </label>}
        <button type="submit"><Icon name="search" />{publicCopy.search}</button>
        {suffix && <Link href={path}>{publicCopy.clearFilters}</Link>}
      </form>
      <div className={styles.catalog}>
        <nav aria-label={publicCopy.menu.categories} className={styles.categories}>
          <Link href={context.menu.href + suffix} aria-current={!category ? "page" : undefined}>{publicCopy.menu.allProducts}</Link>
          <Categories categories={categories} selected={category?.id} suffix={suffix} />
        </nav>
        {results.length ? (
          <ul className={styles.products}>
            {results.map(product => <Listing key={product.id} product={product}
              textual={context.profile.brand.theme.layout === "text"} />)}
          </ul>
        ) : (
          <p className={styles.empty}>{suffix ? publicCopy.menu.noResults : publicCopy.menu.empty}</p>
        )}
      </div>
    </Frame>
  );
}

export function ProductDetail({ context, product }: { context: MenuContext; product: PublicProduct }) {
  return (
    <Frame context={context} product={product}>
      <article className={styles.detail}>
        {product.media.length > 0 && (
          <div className={styles.media}>
            {product.media.map((asset, index) => asset.type === "photo" ? (
              <a key={asset.id} href={asset.url} aria-label={`Ampliar foto ${index + 1} de ${product.name}`}>
                <Image src={asset.url} alt={asset.alt} width={900} height={900}
                  loading={index === 0 ? "eager" : "lazy"} unoptimized />
              </a>
            ) : (
              <video key={asset.id} controls playsInline preload={asset.isCover ? "metadata" : "none"} aria-label={asset.alt} src={asset.url}>
                <a href={asset.url}>Ver vídeo de {product.name}</a>
              </video>
            ))}
          </div>
        )}
        <div>
          <h1>{product.name}</h1>
          <Labels product={product} />
          <p>{product.description}</p>
          <Price value={product.price} />
          {product.variants.length > 0 && (
            <section className={styles.variants}>
              <h2>{publicCopy.menu.variants}</h2>
              <ul>
                {product.variants.map(item => (
                  <li key={item.id}><span>{item.name}</span><Price value={item.price} /></li>
                ))}
              </ul>
            </section>
          )}
          <Link className={styles.back} href={context.menu.href}>{publicCopy.menu.back}</Link>
        </div>
      </article>
    </Frame>
  );
}
