import { Field, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { WeekHours } from "@/components/admin/week-hours";
import { getUnitEditor } from "@/lib/admin/restaurant-data";
import { addUnitHour, removeUnitHour, saveUnitProfile, setUnitMenu } from "@/lib/admin/restaurant-actions";
import { formatPairs } from "@/lib/admin/forms";

export default async function UnitEditorPage({ params, searchParams }: { params: Promise<{ restaurantId: string; unitId: string }>; searchParams: AdminSearch }) {
  const { restaurantId, unitId } = await params;
  const [{ unit, menus, assignments, hours }, feedback] = await Promise.all([getUnitEditor(restaurantId, unitId), searchParams]);
  return <><PageHeader title={unit.name} description="Configurações da unidade." /><FormFeedback params={feedback} />
    <Panel title="Perfil da unidade">
      <form action={saveUnitProfile.bind(null, restaurantId, unitId)} className="grid gap-4 sm:grid-cols-2">
        <Field label="Nome"><input name="name" required defaultValue={unit.name} /></Field><Field label="Slug"><input name="slug" required defaultValue={unit.slug} /></Field>
        <Field label="Endereço"><input name="address_line" required defaultValue={unit.address_line ?? ""} /></Field><Field label="Complemento"><input name="address_complement" defaultValue={unit.address_complement ?? ""} /></Field>
        <Field label="Bairro"><input name="district" defaultValue={unit.district ?? ""} /></Field><Field label="Cidade"><input name="city" required defaultValue={unit.city ?? ""} /></Field>
        <Field label="Estado"><input name="state" defaultValue={unit.state ?? ""} /></Field><Field label="CEP"><input name="postal_code" defaultValue={unit.postal_code ?? ""} /></Field>
        <Field label="Latitude"><input name="latitude" inputMode="decimal" defaultValue={unit.latitude ?? ""} /></Field><Field label="Longitude"><input name="longitude" inputMode="decimal" defaultValue={unit.longitude ?? ""} /></Field>
        <Field label="Fuso horário (IANA)"><input name="time_zone" required defaultValue={unit.time_zone ?? ""} placeholder="America/Sao_Paulo" /></Field>
        <Field label="Contatos" hint="Nome: valor, um por linha"><textarea name="contacts" rows={3} defaultValue={formatPairs(unit.contacts)} /></Field>
        <div><SubmitButton>Salvar dados</SubmitButton></div>
      </form>
    </Panel>
    <Panel title="Horários de funcionamento"><WeekHours hours={hours} canEdit add={addUnitHour.bind(null, restaurantId, unitId)} remove={removeUnitHour.bind(null, restaurantId, unitId)} /></Panel>
    <Panel title="Cardápios desta unidade">
      {!menus.length && <p>Nenhum cardápio cadastrado para a marca.</p>}
      {menus.map((menu) => {
        const enabled = assignments.find((item) => item.unit_id === unitId && item.menu_id === menu.id)?.enabled ?? false;
        return <div className="flex items-center justify-between gap-3 border-b border-gray-200 py-3" key={menu.id}><div><strong>{menu.name}</strong><p className="text-sm">{enabled ? "Associado" : "Desassociado"}</p></div><form action={setUnitMenu.bind(null, restaurantId, unitId, menu.id, !enabled)}><SubmitButton>{enabled ? "Desassociar" : "Associar"}</SubmitButton></form></div>;
      })}
    </Panel>
  </>;
}
