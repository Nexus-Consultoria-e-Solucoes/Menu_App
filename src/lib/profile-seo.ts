import "server-only";
import type { Metadata } from "next";
import { unitAddress, unitPath, type PublicProfile } from "./public-profile";
import { market } from "./localization/pt-BR";

const weekdays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];

export function publicUrl(path: string) {
  const domain = process.env.VERCEL_PROJECT_PRODUCTION_URL;
  const site = process.env.NEXT_PUBLIC_SITE_URL || (domain && `https://${domain}`) ||
    (process.env.NODE_ENV === "development" && `http://localhost:${process.env.PORT || "3000"}`);
  if (!site) return undefined;
  return new URL(path, site).href;
}

function canonical({ brand, unit }: PublicProfile) {
  return publicUrl(unit ? unitPath(brand, unit) : `/${brand.slug}`);
}

function profileName({ brand, unit }: PublicProfile) {
  return unit && unit.name !== brand.name ? `${brand.name} — ${unit.name}` : brand.name;
}

export function profileMetadata(profile: PublicProfile): Metadata {
  const { brand, unit } = profile;
  const url = canonical(profile);
  const title = `${profileName(profile)} | Menu App`;
  const description = [
    unit ? unitAddress(unit) : "",
    brand.description || `Conheça ${brand.name} e consulte as informações das unidades.`,
  ].filter(Boolean).join(". ");
  return {
    title, description,
    alternates: url ? { canonical: url } : undefined,
    openGraph: { title, description, url, type: "website", locale: market.openGraphLocale, siteName: "Menu App" },
  };
}

export function profileSchema(profile: PublicProfile) {
  const { brand, unit } = profile;
  return {
    "@context": "https://schema.org",
    "@type": unit ? "Restaurant" : "Organization",
    name: profileName(profile),
    description: brand.description || undefined,
    url: canonical(profile),
    servesCuisine: unit && brand.cuisines.length ? brand.cuisines.map(item => item.name) : undefined,
    address: unit && unitAddress(unit) ? {
      "@type": "PostalAddress",
      streetAddress: [unit.address_line, unit.address_complement, unit.district].filter(Boolean).join(", ") || undefined,
      addressLocality: unit.city || undefined,
      addressRegion: unit.state || undefined,
      postalCode: unit.postal_code || undefined,
    } : undefined,
    geo: unit && unit.latitude != null && unit.longitude != null ? {
      "@type": "GeoCoordinates", latitude: unit.latitude, longitude: unit.longitude,
    } : undefined,
    openingHoursSpecification: unit?.hours.length ? unit.hours.map(hour => ({
      "@type": "OpeningHoursSpecification",
      dayOfWeek: `https://schema.org/${weekdays[hour.day_of_week]}`,
      opens: hour.opens_at.slice(0, 5),
      closes: hour.closes_at.slice(0, 5),
    })) : undefined,
  };
}
