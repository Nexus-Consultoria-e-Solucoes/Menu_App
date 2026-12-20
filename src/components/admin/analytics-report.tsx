import { Field, Notice, PageHeader, Panel, SubmitButton } from "@/components/admin";
import type { AnalyticsReport as Report } from "@/lib/admin/analytics";

const deviceLabels: Record<string, string> = { desktop: "Computador", mobile: "Celular", tablet: "Tablet", other: "Outros" };
const number = new Intl.NumberFormat("pt-BR");

export function AnalyticsReport({ report }: { report: Report }) {
  const { metrics, start, end, invalidPeriod } = report;
  const summaries = metrics.filter((row) => ["access", "category_view", "product_view"].includes(row.dimension));
  const dimensions = [
    ["day", "Acessos por dia (UTC)"], ["device", "Dispositivos"], ["referrer", "Origens do tráfego"],
    ["unit", "Acessos por unidade e marca"], ["category", "Visualizações de categorias"], ["product", "Visualizações de produtos"], ["product_duration", "Tempo médio por produto"],
  ];

  return <>
    <PageHeader title="Analytics" description="Acompanhe as visualizações das páginas públicas, com período em UTC." />
    <Panel title="Período"><form method="get" className="grid items-end gap-3 sm:grid-cols-3">
      <Field label="Data inicial"><input name="inicio" type="date" defaultValue={start} required /></Field>
      <Field label="Data final"><input name="fim" type="date" defaultValue={end} required /></Field>
      <div><SubmitButton>Aplicar período</SubmitButton></div>
    </form></Panel>
    {invalidPeriod ? <Notice tone="error">A data inicial deve ser anterior ou igual à data final.</Notice> : <>
      <div className="grid gap-4 sm:grid-cols-3">{summaries.map((row) => <Panel key={row.dimension} title={row.label}><p className="text-3xl font-semibold tabular-nums">{number.format(row.total)}</p></Panel>)}</div>
      <div className="grid gap-4 xl:grid-cols-2">{dimensions.map(([dimension, title]) => {
        const rows = metrics.filter((row) => row.dimension === dimension).sort((a, b) => dimension === "day" ? a.label.localeCompare(b.label) : b.total - a.total);
        return <Panel key={dimension} title={title}>
          {rows.length ? <table className="w-full text-sm"><thead><tr className="border-b border-gray-200 text-left"><th scope="col" className="py-2">{dimension === "day" ? "Data" : "Origem / conteúdo"}</th><th scope="col" className="text-right">Total</th></tr></thead><tbody>
            {rows.map((row, index) => <tr key={`${row.label}-${index}`} className="border-b border-gray-200"><td className="py-2">{dimension === "device" ? deviceLabels[row.label] ?? row.label : dimension === "day" ? row.label.split("-").reverse().join("/") : row.label}</td><td className="text-right tabular-nums">{dimension === "product_duration" ? `${number.format(Math.round(row.total / 1000))} s` : number.format(row.total)}</td></tr>)}
          </tbody></table> : <p className="text-sm text-gray-600">Sem registros no período.</p>}
        </Panel>;
      })}</div>
    </>}
  </>;
}
