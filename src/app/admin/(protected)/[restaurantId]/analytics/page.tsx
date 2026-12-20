import { AnalyticsReport } from "@/components/admin/analytics-report";
import { getAnalytics, type AnalyticsSearch } from "@/lib/admin/analytics";

export default async function Page({ params, searchParams }: { params: Promise<{ restaurantId: string }>; searchParams: AnalyticsSearch }) {
  const { restaurantId } = await params;
  return <AnalyticsReport report={await getAnalytics(searchParams, restaurantId)} />;
}
