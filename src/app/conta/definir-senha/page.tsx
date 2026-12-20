import { AuthForm, AuthLayout } from "@/components/auth";
import { updatePassword } from "@/lib/auth/actions";
import { authMessages, type AuthSearch } from "@/lib/auth/messages";

export const metadata = { title: "Definir senha | Menu App", robots: { index: false } };

export default async function PasswordPage({ searchParams }: { searchParams: AuthSearch }) {
  return (
    <AuthLayout title="Defina sua senha" description="Escolha uma senha com pelo menos oito caracteres.">
      <AuthForm mode="password" action={updatePassword} {...authMessages(await searchParams)} />
    </AuthLayout>
  );
}
