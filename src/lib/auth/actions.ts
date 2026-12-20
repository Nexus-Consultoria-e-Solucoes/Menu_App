"use server";

import { redirect } from "next/navigation";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { ensureCustomerProfile, getActor, roleHome } from "./access";
import { safeReturnPath, siteOrigin } from "./paths";

function field(data: FormData, name: string) {
  const value = data.get(name);
  return typeof value === "string" ? value : "";
}

function errorAt(path: string, reason: string): never {
  redirect(`${path}?${new URLSearchParams({ erro: reason })}`);
}

async function authenticate(data: FormData, path: string) {
  const email = field(data, "email").trim();
  const password = field(data, "password");
  if (!email || !password) errorAt(path, "credenciais");

  const client = await createSupabaseServerClient();
  const { error } = await client.auth.signInWithPassword({ email, password });
  if (error) errorAt(path, "credenciais");
}

export async function loginCustomer(data: FormData) {
  await authenticate(data, "/login");
  await ensureCustomerProfile();
  const next = safeReturnPath(field(data, "next"));
  redirect(next.startsWith("/admin") || next.startsWith("/super-admin") ? "/conta" : next);
}

export async function loginAdministrator(data: FormData) {
  await authenticate(data, "/admin/login");
  const actor = await getActor();
  if (!actor || actor.role === "customer") errorAt("/admin/login", "sem-acesso");
  redirect(roleHome(actor));
}

export async function registerCustomer(data: FormData) {
  const email = field(data, "email").trim();
  const password = field(data, "password");
  if (!email || password.length < 8) errorAt("/conta/cadastro", "senha-minima");

  const client = await createSupabaseServerClient();
  const { data: registration, error } = await client.auth.signUp({
    email, password, options: { emailRedirectTo: `${siteOrigin()}/auth/confirm` },
  });

  if (error) errorAt("/conta/cadastro", "cadastro");
  if (!registration.session) redirect("/login?mensagem=confirme-email");
  await ensureCustomerProfile();
  redirect("/conta");
}

export async function requestPasswordReset(data: FormData) {
  const email = field(data, "email").trim();
  if (!email) errorAt("/conta/recuperar-senha", "credenciais");

  const client = await createSupabaseServerClient();
  await client.auth.resetPasswordForEmail(email, { redirectTo: `${siteOrigin()}/auth/confirm` });
  redirect("/conta/recuperar-senha?mensagem=recuperacao");
}

export async function updatePassword(data: FormData) {
  const password = field(data, "password");
  if (password.length < 8) errorAt("/conta/definir-senha", "senha-minima");

  const client = await createSupabaseServerClient();
  const { error } = await client.auth.updateUser({ password });
  if (error) errorAt("/conta/definir-senha", "senha-invalida");

  const actor = await getActor();
  if (!actor) redirect("/login?mensagem=senha-alterada");
  redirect(roleHome(actor));
}

export async function signOut() {
  const client = await createSupabaseServerClient();
  await client.auth.signOut();
  redirect("/");
}
