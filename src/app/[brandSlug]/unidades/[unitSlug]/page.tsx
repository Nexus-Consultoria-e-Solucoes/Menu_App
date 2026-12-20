import { RestaurantProfile } from "@/components/public/restaurant-profile";
import { PageAnalytics } from "@/components/public/page-analytics";
import { getPublicProfile } from "@/lib/public-profile";
import { profileMetadata } from "@/lib/profile-seo";

export const dynamic = "force-dynamic";

type Props = { params: Promise<{ brandSlug: string; unitSlug: string }> };

export async function generateMetadata({ params }: Props) {
  const { brandSlug, unitSlug } = await params;
  return profileMetadata(await getPublicProfile(brandSlug, unitSlug));
}

export default async function UnitPage({ params }: Props) {
  const { brandSlug, unitSlug } = await params;
  const profile = await getPublicProfile(brandSlug, unitSlug);
  return <><PageAnalytics restaurantId={profile.brand.id} unitId={profile.unit?.id} /><RestaurantProfile profile={profile} /></>;
}
