import Link from "next/link";
import { AuthLayout } from "@/components/auth";
import { SubmitButton } from "@/components/admin";
import { signOut } from "@/lib/auth/actions";
import { ensureCustomerProfile, requireActor, roleHome } from "@/lib/auth/access";

export const metadata = { title: "Minha conta | Menu App", robots: { index: false } };

export default async function CustomerAccountPage() {
  const actor = await requireActor();
  if (!actor.hasCustomerProfile) await ensureCustomerProfile();

  return (
    <AuthLayout title="Minha conta" description={actor.email ?? undefined}>
      <div className="grid gap-4 text-sm">
        <Link className="underline" href="/">Explorar restaurantes</Link>
        {actor.role !== "customer" && <Link className="underline" href={roleHome(actor)}>Portal administrativo</Link>}
        <form action={signOut}><SubmitButton>Sair</SubmitButton></form>
      </div>
    </AuthLayout>
  );
}
