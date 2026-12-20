import type { ReactNode } from "react";
import { Field, Notice, PageHeader, Panel, SubmitButton, Wordmark } from "@/components/admin";
import { copy } from "@/components/admin/copy";
import styles from "@/components/admin/admin.module.css";

export function AuthLayout({ title, description, children }: {
  title: string; description?: ReactNode; children: ReactNode;
}) {
  return (
    <main className={`${styles.theme} ${styles.auth}`}>
      <div className="min-w-0 w-full max-w-md space-y-5">
        <Wordmark />
        <Panel>
          <PageHeader title={title} description={description} />
          {children}
        </Panel>
      </div>
    </main>
  );
}

type AuthFormProps = {
  mode: keyof typeof copy.submit;
  action: (data: FormData) => void | Promise<void>;
  children?: ReactNode;
  error?: string;
  message?: string;
};

export function AuthForm({ mode, action, children, error, message }: AuthFormProps) {
  const login = mode === "login";
  return (
    <form action={action} className="grid gap-4">
      {error && <Notice tone="error">{error}</Notice>}
      {message && <Notice tone="success">{message}</Notice>}
      {mode !== "password" && (
        <Field label={copy.email}>
          <input type="email" name="email" autoComplete="username" required />
        </Field>
      )}
      {mode !== "recover" && (
        <Field label={mode === "password" ? copy.newPassword : copy.password}>
          <input type="password" name="password" autoComplete={login ? "current-password" : "new-password"} minLength={login ? undefined : 8} required />
        </Field>
      )}
      {children}
      <SubmitButton>{copy.submit[mode]}</SubmitButton>
    </form>
  );
}
