import type { CSSProperties } from "react";

export const typographyPresets = {
  "poppins-lexend": {
    name: "Poppins + Lexend",
    heading: 'Poppins, "Segoe UI", sans-serif',
    body: '"Lexend Variable", "Segoe UI", system-ui, sans-serif',
  },
  bairro: {
    name: "Guia de bairro",
    heading: 'Fraunces, Georgia, "Noto Serif", serif',
    body: '"Source Sans 3", "Segoe UI", system-ui, sans-serif',
  },
  vitrine: {
    name: "Vitrine contemporânea",
    heading: '"Avenir Next", "Trebuchet MS", ui-rounded, system-ui, sans-serif',
    body: '"Segoe UI", "Helvetica Neue", system-ui, sans-serif',
  },
  carta: {
    name: "Carta clássica",
    heading: '"Palatino Linotype", Palatino, "Book Antiqua", "Times New Roman", serif',
    body: 'Georgia, Cambria, "Noto Serif", serif',
  },
} as const;

export type TypographyId = keyof typeof typographyPresets;
export const defaultTypography: TypographyId = "poppins-lexend";

export function typographyStyle(value: unknown) {
  const id = typeof value === "string" && Object.hasOwn(typographyPresets, value)
    ? value as TypographyId
    : defaultTypography;
  const { heading, body } = typographyPresets[id];
  return { "--title": heading, "--body": body } as CSSProperties;
}
