import type { Metadata } from "next";
import type { ReactNode } from "react";
import { market } from "@/lib/localization/pt-BR";
import "@fontsource-variable/lexend/wght.css";
import "@fontsource/poppins/400.css";
import "@fontsource/poppins/500.css";
import "@fontsource/poppins/600.css";
import "@fontsource/poppins/700.css";
import "./globals.css";

export const metadata: Metadata = {
  title: "Menu App",
  description: "Descubra restaurantes e consulte seus cardápios digitais.",
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang={market.locale}>
      <body>{children}</body>
    </html>
  );
}
