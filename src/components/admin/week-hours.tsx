import { Field, SubmitButton } from "@/components/admin";
import { weekdays as days, publicCopy } from "@/lib/localization/pt-BR";

export type HourRow = { id: string; day_of_week: number; opens_at: string; closes_at: string };

export function WeekHours({ hours, add, remove, canEdit }: { hours: HourRow[]; add: (data: FormData) => Promise<void>; remove: (id: string) => Promise<void>; canEdit: boolean }) {
  return <div className="grid gap-4">
    {hours.map((hour) => <div key={hour.id} className="flex items-center justify-between gap-3 border-b border-gray-200 py-2">
      <span>{days[hour.day_of_week]} · {hour.opens_at === hour.closes_at ? publicCopy.profile.allDay : `${hour.opens_at.slice(0, 5)} às ${hour.closes_at.slice(0, 5)}`}</span>
      {canEdit && <form action={remove.bind(null, hour.id)}><button type="submit" className="text-sm underline">Remover</button></form>}
    </div>)}
    {canEdit && <form action={add} className="grid items-end gap-3 sm:grid-cols-4">
      <Field label="Dia"><select name="day_of_week">{days.map((day, index) => <option key={day} value={index}>{day}</option>)}</select></Field>
      <Field label="Abre às"><input type="time" name="opens_at" required /></Field>
      <Field label="Fecha às"><input type="time" name="closes_at" required /></Field>
      <SubmitButton>Adicionar horário</SubmitButton>
    </form>}
  </div>;
}
