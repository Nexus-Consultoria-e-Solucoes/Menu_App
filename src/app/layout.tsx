import type { Metadata } from "next";
import type { ReactNode } from "react";
import { market } from "@/lib/localization/pt-BR";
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
