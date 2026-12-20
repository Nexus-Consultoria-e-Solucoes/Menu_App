import Link from "next/link";
import { AuthForm, AuthLayout } from "@/components/auth";
import { loginCustomer } from "@/lib/auth/actions";
import { authMessages, type AuthSearch } from "@/lib/auth/messages";

export const metadata = { title: "Entrar | Menu App", robots: { index: false } };

export default async function LoginPage({ searchParams }: { searchParams: AuthSearch }) {
  const params = await searchParams;
  return (
    <AuthLayout title="Entre na sua conta" description="Seu perfil de cliente no Menu App.">
      <AuthForm mode="login" action={loginCustomer} {...authMessages(params)}>
        {params.next && <input type="hidden" name="next" value={params.next} />}
        <Link className="text-sm underline" href="/conta/recuperar-senha">Esqueci minha senha</Link>
      </AuthForm>
      <div className="mt-5 space-y-3 text-sm">
        <p>Primeiro acesso? <Link className="underline" href="/conta/cadastro">Criar conta de cliente</Link></p>
        <p><Link className="underline" href="/admin/login">Acesso administrativo</Link></p>
      </div>
    </AuthLayout>
  );
}
