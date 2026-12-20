import { MenuCatalog } from "@/components/public/menu";
import { PageAnalytics } from "@/components/public/page-analytics";
import { readCategory, menuMetadata, type MenuParams, type Search } from "@/lib/menu/pages";

export const dynamic = "force-dynamic";

type Props = {
  params: Promise<MenuParams & { categorySlug: string }>;
  searchParams: Promise<Search>;
};

async function load(params: Props["params"]) {
  const { brandSlug, unitSlug, menuSlug, categorySlug } = await params;
  return readCategory(brandSlug, unitSlug, menuSlug, categorySlug);
}

export async function generateMetadata({ params }: Props) {
  return menuMetadata(await load(params));
}

export default async function Page({ params, searchParams }: Props) {
  const data = await load(params);
  return <><PageAnalytics restaurantId={data.context.profile.brand.id} unitId={data.context.profile.unit?.id} menuId={data.context.menu.id} categoryId={data.category.id} /><MenuCatalog {...data} search={await searchParams} /></>;
}
