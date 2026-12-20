import { ProductDetail } from "@/components/public/menu";
import { PageAnalytics } from "@/components/public/page-analytics";
import { readProduct, menuMetadata, type MenuParams } from "@/lib/menu/pages";

export const dynamic = "force-dynamic";

type Props = {
  params: Promise<MenuParams & { productSlug: string }>;
};

async function load(params: Props["params"]) {
  const { brandSlug, unitSlug, menuSlug, productSlug } = await params;
  return readProduct(brandSlug, unitSlug, menuSlug, productSlug);
}

export async function generateMetadata({ params }: Props) {
  return menuMetadata(await load(params));
}

export default async function Page({ params }: Props) {
  const data = await load(params);
  return <><PageAnalytics restaurantId={data.context.profile.brand.id} unitId={data.context.profile.unit?.id} menuId={data.context.menu.id} productId={data.product.id} /><ProductDetail {...data} /></>;
}
