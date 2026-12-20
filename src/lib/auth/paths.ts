export function safeReturnPath(value: string | null | undefined, fallback = "/conta") {
  if (!value || !value.startsWith("/") || value.startsWith("//") || value.includes("\\")) {
    return fallback;
  }
  try {
    const parsed = new URL(value, "https://menu.invalid");
    return parsed.origin === "https://menu.invalid" ? `${parsed.pathname}${parsed.search}${parsed.hash}` : fallback;
  } catch {
    return fallback;
  }
}

export function siteOrigin() {
  const vercelDomain = process.env.VERCEL_PROJECT_PRODUCTION_URL;
  const origin = process.env.NEXT_PUBLIC_SITE_URL || (vercelDomain ? `https://${vercelDomain}` : "");

  if (origin) return new URL(origin).origin;
  if (process.env.NODE_ENV === "development") return "http://127.0.0.1:3000";

  throw new Error("Configure NEXT_PUBLIC_SITE_URL para os links de autenticação.");
}
