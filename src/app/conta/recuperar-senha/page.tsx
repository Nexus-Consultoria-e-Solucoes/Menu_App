import Link from "next/link";
import { AuthForm, AuthLayout } from "@/components/auth";
import { requestPasswordReset } from "@/lib/auth/actions";
import { authMessages, type AuthSearch } from "@/lib/auth/messages";

export const metadata = { title: "Recuperar senha | Menu App", robots: { index: false } };

export default async function PasswordRecoveryPage({ searchParams }: { searchParams: AuthSearch }) {
  return (
    <AuthLayout title="Recuperar senha" description="Enviaremos as instruções de recuperação ao seu e-mail.">
      <AuthForm mode="recover" action={requestPasswordReset} {...authMessages(await searchParams)} />
      <p className="mt-5 text-sm"><Link className="underline" href="/login">Voltar ao login</Link></p>
    </AuthLayout>
  );
}
