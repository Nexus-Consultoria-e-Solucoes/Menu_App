import { Field, Notice, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { getBrandSettings } from "@/lib/admin/restaurant-data";
import { saveBrandCuisines, saveBrandProfile } from "@/lib/admin/restaurant-actions";
import { formatPairs } from "@/lib/admin/forms";
import { directoryPalette, palettes } from "@/lib/theme/palettes";
import { defaultTypography, typographyPresets } from "@/lib/theme/typography";
import { MediaUpload } from "@/components/admin/media-upload";
import { saveBrandAsset } from "@/lib/admin/media-actions";
import Image from "next/image";

export default async function ProfileSettingsPage({ params, searchParams }: { params: Promise<{ restaurantId: string }>; searchParams: AdminSearch }) {
  const { restaurantId } = await params;
  const [{ actor, restaurant, cuisines, selectedCuisines, limits }, feedback] = await Promise.all([getBrandSettings(restaurantId), searchParams]);
  const theme = restaurant.theme ?? {};
  const canEdit = actor.manageSharedContent;

  return <>
    <PageHeader title="Perfil e aparência" description="Configure a identidade compartilhada pela marca." />
    <FormFeedback params={feedback} />
    {!canEdit && <Notice>As configurações compartilhadas podem ser editadas por administradores com essa permissão.</Notice>}
    <Panel title="Dados da marca">
      <form action={saveBrandProfile.bind(null, restaurantId)} className="grid gap-5">
        <fieldset disabled={!canEdit} className="grid gap-4 sm:grid-cols-2">
          <Field label="Nome"><input name="name" defaultValue={restaurant.name} required /></Field>
          <Field label="Descrição"><textarea name="description" defaultValue={restaurant.description ?? ""} rows={4} /></Field>
          <Field label="Contatos" hint="Nome: valor, um contato por linha."><textarea name="contacts" defaultValue={formatPairs(restaurant.contacts)} rows={4} /></Field>
          <Field label="Redes sociais" hint="Nome: endereço, um por linha."><textarea name="social_links" defaultValue={formatPairs(restaurant.social_links)} rows={4} /></Field>
        </fieldset>
        <fieldset disabled={!canEdit} className="grid gap-4">
          <legend className="text-lg font-semibold">Paleta de cores</legend>
          <div className="grid gap-3 sm:grid-cols-3 lg:grid-cols-4">
            {Object.entries(palettes).map(([key, colors]) => (
              <label key={key} className="grid cursor-pointer gap-2 rounded-lg border border-gray-200 p-3">
                <span className="flex h-9 overflow-hidden rounded" aria-hidden="true">
                  <span style={{ width: "60%", background: colors.dominant }} /><span style={{ width: "30%", background: colors.secondary }} /><span style={{ width: "10%", background: colors.accent }} />
                </span>
                <span className="flex gap-2 text-sm"><input name="palette" type="radio" value={key} required defaultChecked={key === (theme.palette ?? directoryPalette)} />{colors.name}</span>
              </label>
            ))}
          </div>
          <Field label="Modelo de cardápio"><select name="layout" defaultValue={theme.layout ?? "list"}><option value="list">Lista ilustrada</option><option value="gallery">Galeria</option><option value="text">Carta textual</option></select></Field>
          <Field label="Combinação tipográfica"><select name="typography" defaultValue={theme.typography ?? defaultTypography}>{Object.entries(typographyPresets).map(([key, preset]) => <option key={key} value={key}>{preset.name}</option>)}</select></Field>
          {canEdit && <div><SubmitButton>Salvar alterações</SubmitButton></div>}
        </fieldset>
      </form>
    </Panel>
    <Panel title="Logo e foto de capa">
      <div className="grid gap-5 sm:grid-cols-2">
        <div className="grid gap-3">
          {restaurant.logo_path && <Image src={`/media/brand-logo/${restaurantId}`} alt="Logo do restaurante" width={120} height={120} unoptimized className="size-28 rounded-lg object-cover" />}
          {canEdit && <MediaUpload bucket="restaurant-assets" pathPrefix={`${restaurantId}/assets`} maxPhotoBytes={limits.max_photo_bytes} label="Enviar logo" onUploaded={saveBrandAsset.bind(null, restaurantId, "logo")} />}
        </div>
        <div className="grid gap-3">
          {restaurant.cover_path && <Image src={`/media/brand-cover/${restaurantId}`} alt="Capa do restaurante" width={640} height={240} unoptimized className="h-28 w-full rounded-lg object-cover" />}
          {canEdit && <MediaUpload bucket="restaurant-assets" pathPrefix={`${restaurantId}/assets`} maxPhotoBytes={limits.max_photo_bytes} label="Enviar foto de capa" onUploaded={saveBrandAsset.bind(null, restaurantId, "cover")} />}
        </div>
      </div>
    </Panel>
    <Panel title="Tipos de cozinha">
      <form action={saveBrandCuisines.bind(null, restaurantId)} className="grid gap-4">
        <fieldset disabled={!canEdit} className="grid gap-2 sm:grid-cols-2">
          {cuisines.map((item) => <label className="flex items-center gap-2" key={item.id}><input type="checkbox" name="cuisine_ids" value={item.id} defaultChecked={selectedCuisines.includes(item.id)} />{item.name}</label>)}
          {!cuisines.length && <p>Nenhum tipo de cozinha cadastrado.</p>}
        </fieldset>
        {canEdit && <div><SubmitButton>Salvar tipos de cozinha</SubmitButton></div>}
      </form>
    </Panel>
  </>;
}
