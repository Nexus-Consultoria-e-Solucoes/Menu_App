import { Notice } from "@/components/admin";

export type AdminSearch = Promise<{ sucesso?: string; erro?: string }>;

export function FormFeedback({ params }: { params: { sucesso?: string; erro?: string } }) {
  if (params.erro) return <Notice tone="error">{params.erro}</Notice>;
  if (params.sucesso) return <Notice tone="success">{params.sucesso}</Notice>;
  return null;
}
