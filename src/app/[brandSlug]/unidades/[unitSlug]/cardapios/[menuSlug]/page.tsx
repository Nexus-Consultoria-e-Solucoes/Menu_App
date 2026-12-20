import { MenuCatalog } from "@/components/public/menu";
import { PageAnalytics } from "@/components/public/page-analytics";
import { readMenu, menuMetadata, type MenuParams, type Search } from "@/lib/menu/pages";

export const dynamic = "force-dynamic";

type Props = {
  params: Promise<MenuParams>;
  searchParams: Promise<Search>;
};

async function load(params: Props["params"]) {
  const { brandSlug, unitSlug, menuSlug } = await params;
  return readMenu(brandSlug, unitSlug, menuSlug);
}

export async function generateMetadata({ params }: Props) {
  return menuMetadata(await load(params));
}

export default async function Page({ params, searchParams }: Props) {
  const data = await load(params);
  return <><PageAnalytics restaurantId={data.context.profile.brand.id} unitId={data.context.profile.unit?.id} menuId={data.context.menu.id} /><MenuCatalog {...data} search={await searchParams} /></>;
}
