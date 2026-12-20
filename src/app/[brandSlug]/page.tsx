import { RestaurantProfile } from "@/components/public/restaurant-profile";
import { PageAnalytics } from "@/components/public/page-analytics";
import { getPublicProfile } from "@/lib/public-profile";
import { profileMetadata } from "@/lib/profile-seo";

export const dynamic = "force-dynamic";

type Props = { params: Promise<{ brandSlug: string }> };

export async function generateMetadata({ params }: Props) {
  const { brandSlug } = await params;
  return profileMetadata(await getPublicProfile(brandSlug));
}

export default async function BrandPage({ params }: Props) {
  const { brandSlug } = await params;
  const profile = await getPublicProfile(brandSlug);
  return <><PageAnalytics restaurantId={profile.brand.id} /><RestaurantProfile profile={profile} /></>;
}
