import "server-only";
import { redirect } from "next/navigation";
import { revalidatePath } from "next/cache";

export function ensureDatabase(result: { error: { message: string } | null }) {
  if (result.error) throw new Error(result.error.message);
  return result;
}

export async function submitChange<T>(returnPath: string, operation: () => Promise<T>, successMessage = "Alterações salvas.") {
  try {
    await operation();
  } catch (error) {
    const message = error instanceof Error ? error.message : "Não foi possível salvar a alteração.";
    redirect(`${returnPath}?${new URLSearchParams({ erro: message })}`);
  }

  revalidatePath("/", "layout");
  redirect(`${returnPath}?${new URLSearchParams({ sucesso: successMessage })}`);
}
