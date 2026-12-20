import "server-only";
import { cache } from "react";
import type { Metadata } from "next";
import {
  getMenuContext, getMenuCategory, getMenuProduct, getMenuCatalog, redirectHistoricalPath,
  type MenuContext, type PublicCategory, type PublicProduct,
} from "@/lib/public-menu";
import { publicUrl } from "@/lib/profile-seo";
import { market } from "@/lib/localization/pt-BR";

export type MenuParams = { brandSlug: string; unitSlug: string; menuSlug: string };
export type Search = { q?: string | string[]; alimentar?: string | string[]; todos?: string | string[] };

function menuPath(brand: string, unit: string, menu: string) {
  return `/${brand}/unidades/${unit}/cardapios/${menu}`;
}

export const readMenu = cache(async (brand: string, unit: string, menu: string) => {
  const context = await getMenuContext(brand, unit, menu);
  redirectHistoricalPath(menuPath(brand, unit, menu), context.menu.href);
  return { context, ...await getMenuCatalog(context) };
});

export const readCategory = cache(async (brand: string, unit: string, menu: string, slug: string) => {
  const context = await getMenuContext(brand, unit, menu);
  const catalog = await getMenuCategory(context, slug);
  redirectHistoricalPath(`${menuPath(brand, unit, menu)}/categorias/${slug}`, catalog.category.href);
  return { context, ...catalog };
});

export const readProduct = cache(async (brand: string, unit: string, menu: string, slug: string) => {
  const context = await getMenuContext(brand, unit, menu);
  const product = await getMenuProduct(context, slug);
  redirectHistoricalPath(`${menuPath(brand, unit, menu)}/produtos/${slug}`, product.href);
  return { context, product };
});

export type MenuPageData = { context: MenuContext; category?: PublicCategory; product?: PublicProduct };

export function menuMetadata({ context, product, category }: MenuPageData): Metadata {
  const { profile: { brand, unit }, menu } = context;
  const url = publicUrl((product ?? category ?? menu).href);
  const title = [...new Set([product?.name ?? category?.name, menu.name, brand.name, unit?.name])]
    .filter(Boolean).join(" · ");
  const description = product?.description || menu.description || `Consulte o cardápio de ${brand.name} nesta unidade.`;
  const photo = product?.media.find(item => item.type === "photo");
  const image = photo ? publicUrl(photo.url) : undefined;
  return {
    title, description,
    alternates: url ? { canonical: url } : undefined,
    robots: product?.availability === "unavailable_hidden" ? { index: false } : undefined,
    openGraph: {
      title, description, url, type: "website", locale: market.openGraphLocale, siteName: "Menu App",
      images: image && photo ? [{ url: image, alt: photo.alt }] : undefined,
    },
  };
}

export function menuSchema({ context, product, category }: MenuPageData) {
  const item = product ?? category ?? context.menu;
  return {
    "@context": "https://schema.org",
    "@type": product ? "MenuItem" : category ? "MenuSection" : "Menu",
    name: item.name,
    url: publicUrl(item.href),
    description: product?.description ?? context.menu.description ?? undefined,
    image: product?.media.filter(media => media.type === "photo").map(media => publicUrl(media.url)).filter(Boolean),
    offers: product && product.price !== null ? {
      "@type": "Offer",
      price: (product.price / 100).toFixed(2),
      priceCurrency: market.currency,
      availability: product.availability === "available" ? "https://schema.org/InStock" : "https://schema.org/OutOfStock",
    } : undefined,
  };
}
