import { Field, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { getMediaLimits, getStorageUsage } from "@/lib/admin/data";
import { updateMediaLimits } from "@/lib/admin/super-actions";

export default async function SettingsPage({ searchParams }: { searchParams: AdminSearch }) {
  const [limits, usage, feedback] = await Promise.all([getMediaLimits(), getStorageUsage(), searchParams]);
  return (
    <>
      <PageHeader title="Configurações" description="Limites de mídias dos produtos na plataforma." />
      <FormFeedback params={feedback} />
      <Panel title="Limites por produto">
        <form action={updateMediaLimits} className="grid gap-4 sm:grid-cols-2">
          <Field label="Quantidade máxima de fotos"><input name="max_photos_per_product" type="number" min={0} required defaultValue={limits.max_photos_per_product} /></Field>
          <Field label="Tamanho máximo por foto (MB)"><input name="max_photo_mb" min={1} type="number" required defaultValue={limits.max_photo_bytes / 1_000_000} /></Field>
          <Field label="Quantidade máxima de vídeos"><input name="max_videos_per_product" type="number" min={0} max={3} required defaultValue={limits.max_videos_per_product} /></Field>
          <Field label="Tamanho máximo por vídeo (MB)"><input name="max_video_mb" type="number" min={1} required defaultValue={limits.max_video_bytes / 1_000_000} /></Field>
          <div><SubmitButton>Salvar limites</SubmitButton></div>
        </form>
      </Panel>
      <Panel title="Armazenamento utilizado">
        <div className="grid gap-4 sm:grid-cols-2">{usage.map((row) => <div key={row.bucket_name} className="rounded-md border border-gray-200 p-4">
          <p className="font-medium">{row.bucket_name === "restaurant-assets" ? "Logos e capas das marcas" : "Fotos e vídeos dos produtos"}</p>
          <p className="mt-2 text-xl font-semibold tabular-nums">{Intl.NumberFormat("pt-BR", { maximumFractionDigits: 2 }).format(row.bytes / 1_000_000)} MB</p><p className="text-sm">{row.files} arquivos</p>
        </div>)}</div>
      </Panel>
    </>
  );
}
