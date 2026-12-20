export function formValue(data: FormData, name: string) {
  const value = data.get(name);
  return typeof value === "string" ? value.trim() : "";
}

export function formRequired(data: FormData, name: string) {
  const value = formValue(data, name);
  if (!value) throw new Error(`O campo ${name} é obrigatório.`);
  return value;
}

export function formSlug(data: FormData) {
  const slug = formRequired(data, "slug");
  if (!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(slug)) {
    throw new Error("Use apenas letras minúsculas, números e hífens no endereço.");
  }
  return slug;
}

export function formStatus(data: FormData) {
  const status = formRequired(data, "status");
  if (!["active", "inactive", "suspended"].includes(status)) throw new Error("Situação inválida.");
  return status;
}

export function formPairs(data: FormData, name: string) {
  const fields: Record<string, string> = {};
  for (const line of formValue(data, name).split(/\r?\n/)) {
    if (!line.trim()) continue;
    const separator = line.indexOf(":");
    if (separator < 1) throw new Error("Informe cada contato ou rede social no formato nome: valor.");
    const key = line.slice(0, separator).trim();
    const value = line.slice(separator + 1).trim();
    if (key && value) fields[key] = value;
  }
  return fields;
}

export function formatPairs(value: unknown) {
  if (!value || typeof value !== "object" || Array.isArray(value)) return "";
  return Object.entries(value).filter((entry) => typeof entry[1] === "string")
    .map(([key, text]) => `${key}: ${text}`).join("\n");
}

export function formInteger(data: FormData, name: string, minimum = 0) {
  const raw = formRequired(data, name);
  const value = Number(raw);
  if (!Number.isSafeInteger(value) || value < minimum) throw new Error(`Valor inválido para ${name}.`);
  return value;
}

export function formCoordinates(data: FormData) {
  const rawLatitude = formValue(data, "latitude").replace(",", ".");
  const rawLongitude = formValue(data, "longitude").replace(",", ".");
  if (!rawLatitude && !rawLongitude) return { latitude: null, longitude: null };
  const latitude = Number(rawLatitude);
  const longitude = Number(rawLongitude);
  if (!rawLatitude || !rawLongitude || !Number.isFinite(latitude) || !Number.isFinite(longitude) || Math.abs(latitude) > 90 || Math.abs(longitude) > 180) {
    throw new Error("Informe latitude e longitude válidas, ou deixe ambos os campos vazios.");
  }
  return { latitude, longitude };
}

export function formPrice(data: FormData, name: string) {
  const normalized = formRequired(data, name).replace(",", ".");
  if (!/^\d+(?:\.\d{1,2})?$/.test(normalized)) throw new Error("Informe um valor monetário válido.");
  const [reais, cents = ""] = normalized.split(".");
  const value = Number(reais) * 100 + Number(cents.padEnd(2, "0"));
  if (!Number.isSafeInteger(value)) throw new Error("Valor monetário inválido.");
  return value;
}
