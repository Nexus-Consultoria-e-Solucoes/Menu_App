import Link from "next/link";
import { DirectoryResults, DirectorySearch } from "@/components/public/directory";
import { Icon, Neighborhood } from "@/components/public/illustrations";
import { getDirectory } from "@/lib/directory";
import { publicUrl } from "@/lib/profile-seo";
import { market, publicCopy } from "@/lib/localization/pt-BR";
import { directoryPalette, paletteStyle } from "@/lib/theme/palettes";

export const dynamic = "force-dynamic";
export const metadata = {
  title: "Menu App — Encontre restaurantes e cardápios",
  description: "Descubra restaurantes por cidade e tipo de cozinha e consulte seus cardápios digitais.",
  alternates: { canonical: publicUrl("/") },
  openGraph: { title: "Menu App — Encontre restaurantes e cardápios", locale: market.openGraphLocale, type: "website", url: publicUrl("/") },
};

type Params = Record<string, string | string[] | undefined>;

function first(value: Params[string]) {
  return (Array.isArray(value) ? value[0] : value)?.trim() ?? "";
}

export default async function Home({ searchParams }: { searchParams: Promise<Params> }) {
  const { nome, cidade, cozinha } = await searchParams;
  const filters = { nome: first(nome), cidade: first(cidade), cozinha: first(cozinha) };
  const directory = await getDirectory(filters).catch(() => {
    console.error("Falha na consulta do diretório de restaurantes.");
    return null;
  });

  return (
    <main className="directory" style={paletteStyle(directoryPalette)}>
      <header>
        <div className="directory-wrap">
          <nav aria-label="Principal" className="flex items-center justify-between gap-3">
            <Link href="/" className="directory-logo"><Icon name="dish" />Menu App</Link>
            <Link href="/login" className="py-3 font-semibold underline-offset-4 hover:underline">{publicCopy.account}</Link>
          </nav>
          <div className="directory-lead">
            <h1>Onde vamos<br /><em>comer hoje?</em></h1>
            <Neighborhood />
          </div>
        </div>
      </header>
      <div className="directory-wrap">
        <DirectorySearch filters={filters} directory={directory} />
        <DirectoryResults filters={filters} directory={directory} />
      </div>
    </main>
  );
}
