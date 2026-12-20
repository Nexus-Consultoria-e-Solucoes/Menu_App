import "server-only";

import { cache } from "react";
import { notFound, permanentRedirect } from "next/navigation";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";
import { directoryPalette, palettes, type PaletteId } from "@/lib/theme/palettes";

type Fields = Record<string, unknown>;
type Hour = { day_of_week: number; opens_at: string; closes_at: string };
export type PublicUnit = {
  id: string;
  slug: string;
  name: string;
  address_line: string | null;
  address_complement: string | null;
  district: string | null;
  city: string | null;
  state: string | null;
  postal_code: string | null;
  latitude: number | null;
  longitude: number | null;
  time_zone: string | null;
  contacts: Fields;
  hours: Hour[];
};

type Brand = {
  id: string;
  slug: string;
  name: string;
  description: string | null;
  logo_path: string | null;
  cover_path: string | null;
  theme: Fields;
  contacts: Fields;
  social_links: Fields;
  cuisines: { name: string }[];
  units: PublicUnit[];
};

const profileFields = `
  id, slug, name, description, logo_path, cover_path, theme, contacts, social_links,
  cuisines:cuisine_types(name),
  units:restaurant_units(
    id, slug, name, address_line, address_complement, district, city, state,
    postal_code, latitude, longitude, time_zone, contacts, hours:restaurant_unit_hours(day_of_week, opens_at, closes_at)
  )
`;

export function unitPath(brand: Brand, unit: PublicUnit) {
  return `/${brand.slug}/unidades/${unit.slug}`;
}

export function unitAddress(unit: PublicUnit) {
  return [
    unit.address_line, unit.address_complement, unit.district,
    [unit.city, unit.state].filter(Boolean).join(" / "), unit.postal_code,
  ].filter(Boolean).join(", ");
}

function paletteOf(theme: Fields): PaletteId {
  const key = theme.palette;
  return typeof key === "string" && Object.hasOwn(palettes, key)
    ? key as PaletteId
    : directoryPalette;
}

// React compartilha a consulta entre o HTML e os metadados somente na mesma requisição.
export const getPublicProfile = cache(async (brandSlug: string, unitSlug?: string, redirectAliases = true) => {
  const client = createSupabaseAdminClient();
  async function readBrand(column: "slug" | "id", value: string) {
    const { data, error } = await client.from("restaurants")
      .select(profileFields)
      .eq(column, value)
      .eq("status", "active")
      .eq("units.status", "active")
      .eq("cuisines.active", true)
      .maybeSingle()
      .overrideTypes<Brand | null, { merge: false }>();
    if (error) throw error;
    return data;
  }

  let brand = await readBrand("slug", brandSlug);
  if (!brand) {
    const { data: previous, error } = await client.from("restaurant_slug_history")
      .select("restaurant_id").eq("slug", brandSlug).maybeSingle();
    if (error) throw error;
    if (!previous) notFound();
    brand = await readBrand("id", previous.restaurant_id);
    if (!brand) notFound();
  }

  brand.units.sort((a, b) => a.name.localeCompare(b.name, "pt-BR"));
  const palette = paletteOf(brand.theme);
  if (!unitSlug) {
    if (redirectAliases && brand.slug !== brandSlug) permanentRedirect(`/${brand.slug}`);
    return { brand, palette, unit: null };
  }

  let unit = brand.units.find(item => item.slug === unitSlug);
  if (!unit) {
    const { data: previous, error } = await client.from("restaurant_unit_slug_history")
      .select("unit_id").eq("restaurant_id", brand.id).eq("slug", unitSlug).maybeSingle();
    if (error) throw error;
    if (!previous) notFound();
    unit = brand.units.find(item => item.id === previous.unit_id);
    if (!unit) notFound();
  }
  if (redirectAliases && (brand.slug !== brandSlug || unit.slug !== unitSlug)) permanentRedirect(unitPath(brand, unit));

  unit.hours.sort((a, b) => a.day_of_week - b.day_of_week || a.opens_at.localeCompare(b.opens_at));
  return { brand, palette, unit };
});

export type PublicProfile = Awaited<ReturnType<typeof getPublicProfile>>;
