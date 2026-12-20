import Link from "next/link";
import { AuthForm, AuthLayout } from "@/components/auth";
import { loginAdministrator } from "@/lib/auth/actions";
import { authMessages, type AuthSearch } from "@/lib/auth/messages";

export const metadata = { title: "Acesso administrativo | Menu App", robots: { index: false } };

export default async function AdminLoginPage({ searchParams }: { searchParams: AuthSearch }) {
  return (
    <AuthLayout title="Acesso administrativo" description="Entre com as credenciais da sua conta administrativa.">
      <AuthForm mode="login" action={loginAdministrator} {...authMessages(await searchParams)}>
        <Link className="text-sm underline" href="/conta/recuperar-senha">Esqueci minha senha</Link>
      </AuthForm>
      <p className="mt-5 text-sm"><Link className="underline" href="/login">Acesso de clientes</Link></p>
    </AuthLayout>
  );
}
