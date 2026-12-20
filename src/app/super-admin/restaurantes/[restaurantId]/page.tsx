import Link from "next/link";
import { Field, Notice, PageHeader, Panel, SubmitButton } from "@/components/admin";
import { FormFeedback, type AdminSearch } from "@/components/admin/form-feedback";
import { getCentralRestaurant, statusLabel } from "@/lib/admin/data";
import { assignAdministrator, changeRestaurantFeature, createRestaurantUnit, updateRestaurantCentral, updateUnitStatus } from "@/lib/admin/super-actions";

const statuses = [["active", "Ativo"], ["inactive", "Inativo"], ["suspended", "Suspenso"]];

export default async function RestaurantManagementPage({ params, searchParams }: { params: Promise<{ restaurantId: string }>; searchParams: AdminSearch }) {
  const { restaurantId } = await params;
  const [{ brand, units, administrators, features }, feedback] = await Promise.all([getCentralRestaurant(restaurantId), searchParams]);

  function unitOptions(selected: string[]) {
    return units.map((unit) => (
      <label className="flex items-center gap-2" key={unit.id}>
        <input name="unit_ids" type="checkbox" value={unit.id} defaultChecked={selected.includes(unit.id)} />
        {unit.name}
      </label>
    ));
  }

  return (
    <>
      <PageHeader title={brand.name} description={`/${brand.slug}`} actions={<Link className="underline" href={`/admin/${brand.id}`}>Administrar cardápio</Link>} />
      <FormFeedback params={feedback} />
      <Panel title="Dados e situação">
        <form action={updateRestaurantCentral.bind(null, brand.id)} className="grid gap-4 sm:grid-cols-2">
          <Field label="Nome"><input name="name" defaultValue={brand.name} required /></Field>
          <Field label="Slug público"><input name="slug" defaultValue={brand.slug} required /></Field>
          <Field label="Descrição"><textarea name="description" defaultValue={brand.description ?? ""} rows={3} /></Field>
          <Field label="Situação"><select name="status" defaultValue={brand.status}>{statuses.map(([value, label]) => <option key={value} value={value}>{label}</option>)}</select></Field>
          <div><SubmitButton>Salvar marca</SubmitButton></div>
        </form>
      </Panel>
      <Panel title="Unidades">
        {units.length ? units.map((unit) => (
          <div key={unit.id} className="flex flex-wrap items-center justify-between gap-4 border-b border-gray-200 py-3">
            <div><strong>{unit.name}</strong><p className="text-sm">{unit.address_line} · {unit.city} · {statusLabel[unit.status]}</p></div>
            <form action={updateUnitStatus.bind(null, brand.id, unit.id)} className="flex items-end gap-3">
              <Field label="Situação"><select name="status" defaultValue={unit.status}>{statuses.map(([value, label]) => <option key={value} value={value}>{label}</option>)}</select></Field>
              <SubmitButton>Atualizar</SubmitButton>
            </form>
          </div>
        )) : <Notice>Nenhuma unidade cadastrada.</Notice>}
        <form action={createRestaurantUnit.bind(null, brand.id)} className="mt-6 grid gap-4 sm:grid-cols-2">
          <Field label="Nome da unidade"><input name="name" required /></Field>
          <Field label="Slug"><input name="slug" required /></Field>
          <Field label="Endereço"><input name="address_line" required /></Field>
          <Field label="Cidade"><input name="city" required /></Field>
          <Field label="Estado"><input name="state" /></Field>
          <Field label="CEP"><input name="postal_code" /></Field>
          <Field label="Latitude"><input name="latitude" inputMode="decimal" /></Field>
          <Field label="Longitude"><input name="longitude" inputMode="decimal" /></Field>
          <Field label="Fuso horário (IANA)" hint="Exemplo: America/Sao_Paulo"><input name="time_zone" required /></Field>
          <Field label="Situação"><select name="status"><option value="inactive">Inativo</option><option value="active">Ativo</option></select></Field>
          <Field label="Contatos" hint="Um por linha, no formato nome: valor."><textarea name="contacts" rows={3} /></Field>
          <div className="self-end"><SubmitButton>Cadastrar unidade</SubmitButton></div>
        </form>
      </Panel>
      <Panel title="Administradores">
        {administrators.length ? administrators.map((admin) => (
          <form key={admin.user_id} action={assignAdministrator.bind(null, brand.id, admin.user_id)} className="grid gap-3 border-b border-gray-200 py-4">
            <strong>{admin.email}</strong>
            <fieldset><legend className="font-medium">Unidades autorizadas</legend><div className="grid gap-2">{unitOptions(admin.unitIds)}</div></fieldset>
            <label className="flex items-center gap-2"><input name="manage_shared_content" type="checkbox" defaultChecked={admin.manage_shared_content} />Permitir edição do conteúdo compartilhado</label>
            <div><SubmitButton>Atualizar permissões</SubmitButton></div>
          </form>
        )) : <Notice>Nenhum administrador vinculado.</Notice>}
        <form action={assignAdministrator.bind(null, brand.id, null)} className="mt-5 grid gap-4">
          <Field label="E-mail do administrador"><input name="email" type="email" required /></Field>
          <fieldset><legend className="font-medium">Unidades autorizadas</legend><div className="grid gap-2">{unitOptions([])}</div></fieldset>
          <label className="flex items-center gap-2"><input name="manage_shared_content" type="checkbox" />Permitir edição do conteúdo compartilhado</label>
          <div><SubmitButton>Convidar ou vincular administrador</SubmitButton></div>
        </form>
      </Panel>
      <Panel title="Funcionalidades">
        {features.map((feature) => (
          <div className="flex flex-wrap items-center justify-between gap-4 border-b border-gray-200 py-3" key={feature.key}>
            <div><strong>{feature.name}</strong><p className="text-sm">{feature.is_paid ? "Módulo pago" : "Gratuito"}</p></div>
            {feature.key === "menu" ? <span>Ativo</span> : <form action={changeRestaurantFeature.bind(null, brand.id, feature.key)}>
              <input name="enabled" type="hidden" value={String(!feature.enabled)} /><SubmitButton>{feature.enabled ? "Desativar" : "Ativar"}</SubmitButton>
            </form>}
          </div>
        ))}
      </Panel>
    </>
  );
}
