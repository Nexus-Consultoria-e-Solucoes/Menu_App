import Link from "next/link";
import { AuthForm, AuthLayout } from "@/components/auth";
import { registerCustomer } from "@/lib/auth/actions";
import { authMessages, type AuthSearch } from "@/lib/auth/messages";

export const metadata = { title: "Criar conta | Menu App", robots: { index: false } };

export default async function RegisterPage({ searchParams }: { searchParams: AuthSearch }) {
  return (
    <AuthLayout title="Criar conta de cliente">
      <AuthForm mode="signup" action={registerCustomer} {...authMessages(await searchParams)}>
        <p className="text-sm">A senha precisa ter pelo menos oito caracteres.</p>
      </AuthForm>
      <p className="mt-5 text-sm">Já possui conta? <Link className="underline" href="/login">Entrar</Link></p>
    </AuthLayout>
  );
}
