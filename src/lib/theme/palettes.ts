import type { CSSProperties } from "react";

// 60% superfícies, 30% áreas de identidade, 10% ações e destaques.
export const palettes = {
  "guia-de-bairro": {
    name: "Guia de bairro", dominant: "#F7F1E5", secondary: "#315B43",
    accent: "#B95036", text: "#242B24", onSecondary: "#FFFFFF", onAccent: "#FFFFFF",
  },
  "casa-italiana": {
    name: "Casa italiana", dominant: "#FFF4E5", secondary: "#527047",
    accent: "#B43A2C", text: "#29231D", onSecondary: "#FFFFFF", onAccent: "#FFFFFF",
  },
  "cafe-antigo": {
    name: "Café antigo", dominant: "#F4E6D1", secondary: "#67452F",
    accent: "#A4432B", text: "#30241C", onSecondary: "#FFFFFF", onAccent: "#FFFFFF",
  },
  "mare-clara": {
    name: "Maré clara", dominant: "#F0F7F5", secondary: "#36747A",
    accent: "#C04E33", text: "#183538", onSecondary: "#FFFFFF", onAccent: "#FFFFFF",
  },
  "limao-fresco": {
    name: "Limão fresco", dominant: "#F7F7E8", secondary: "#55723D",
    accent: "#A84B23", text: "#283323", onSecondary: "#FFFFFF", onAccent: "#FFFFFF",
  },
  "flor-de-sal": {
    name: "Flor de sal", dominant: "#FFF4F1", secondary: "#88556B",
    accent: "#A63847", text: "#38252D", onSecondary: "#FFFFFF", onAccent: "#FFFFFF",
  },
  "trigo-dourado": {
    name: "Trigo dourado", dominant: "#FAF2DA", secondary: "#806136",
    accent: "#9D3D23", text: "#322719", onSecondary: "#FFFFFF", onAccent: "#FFFFFF",
  },
  "jardim-zen": {
    name: "Jardim zen", dominant: "#F2F3EA", secondary: "#47675A",
    accent: "#985131", text: "#24362D", onSecondary: "#FFFFFF", onAccent: "#FFFFFF",
  },
  "azulejo": {
    name: "Azulejo", dominant: "#F0F4FA", secondary: "#345C87",
    accent: "#B54B32", text: "#223248", onSecondary: "#FFFFFF", onAccent: "#FFFFFF",
  },
  "amendoa": {
    name: "Amêndoa", dominant: "#F8EDE2", secondary: "#765546",
    accent: "#865174", text: "#372921", onSecondary: "#FFFFFF", onAccent: "#FFFFFF",
  },
  "noite-de-vinho": {
    name: "Noite de vinho", dominant: "#261B25", secondary: "#63374F",
    accent: "#E9A579", text: "#FFF2E8", onSecondary: "#FFFFFF", onAccent: "#261B25",
  },
  "brasa": {
    name: "Brasa", dominant: "#261E1B", secondary: "#674336",
    accent: "#F09C59", text: "#FFF1E6", onSecondary: "#FFFFFF", onAccent: "#261E1B",
  },
  "porto-escuro": {
    name: "Porto escuro", dominant: "#14262C", secondary: "#28515B",
    accent: "#F1B66D", text: "#EAF6F4", onSecondary: "#FFFFFF", onAccent: "#14262C",
  },
  "oliva-noturna": {
    name: "Oliva noturna", dominant: "#20271E", secondary: "#475840",
    accent: "#E7B766", text: "#F1F4E6", onSecondary: "#FFFFFF", onAccent: "#20271E",
  },
  "cacau": {
    name: "Cacau", dominant: "#2A1C19", secondary: "#593A31",
    accent: "#E9A68C", text: "#FFF0E4", onSecondary: "#FFFFFF", onAccent: "#2A1C19",
  },
  "berinjela": {
    name: "Berinjela", dominant: "#261D31", secondary: "#523C65",
    accent: "#EBA4C2", text: "#F7EFFB", onSecondary: "#FFFFFF", onAccent: "#261D31",
  },
  "cobre-urbano": {
    name: "Cobre urbano", dominant: "#222526", secondary: "#41484A",
    accent: "#E49C69", text: "#F4F1EB", onSecondary: "#FFFFFF", onAccent: "#222526",
  },
  "azul-profundo": {
    name: "Azul profundo", dominant: "#172238", secondary: "#30476C",
    accent: "#F1B663", text: "#EDF3FF", onSecondary: "#FFFFFF", onAccent: "#172238",
  },
  "cafe-verde": {
    name: "Café verde", dominant: "#182921", secondary: "#355747",
    accent: "#D6B66D", text: "#EAF5EC", onSecondary: "#FFFFFF", onAccent: "#182921",
  },
  "ameixa-quente": {
    name: "Ameixa quente", dominant: "#301C2A", secondary: "#65394D",
    accent: "#F0AE80", text: "#FFF0EF", onSecondary: "#FFFFFF", onAccent: "#301C2A",
  },
} as const;

export type PaletteId = keyof typeof palettes;
export const directoryPalette: PaletteId = "guia-de-bairro";

export function paletteStyle(id: PaletteId) {
  const colors = palettes[id];
  return {
    "--dominant": colors.dominant,
    "--secondary": colors.secondary,
    "--accent": colors.accent,
    "--ink": colors.text,
    "--on-secondary": colors.onSecondary,
    "--on-accent": colors.onAccent,
  } as CSSProperties;
}
