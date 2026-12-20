import { AnalyticsReport } from "@/components/admin/analytics-report";
import { getAnalytics, type AnalyticsSearch } from "@/lib/admin/analytics";

export default async function Page({ searchParams }: { searchParams: AnalyticsSearch }) {
  return <AnalyticsReport report={await getAnalytics(searchParams)} />;
}
