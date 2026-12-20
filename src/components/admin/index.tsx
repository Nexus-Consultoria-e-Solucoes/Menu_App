import Link from "next/link";
import type { ReactNode } from "react";
import { Icon } from "@/components/public/illustrations";
import { copy } from "./copy";
import styles from "./admin.module.css";

export { DataTable, SubmitButton } from "./controls";

type ShellProps = {
  role: keyof typeof copy.portal;
  userLabel: string;
  nav: readonly { label: string; href: string; active?: boolean }[];
  context?: ReactNode;
  accountActions?: ReactNode;
  children: ReactNode;
};

export function Wordmark() {
  return <Link className={styles.brand} href="/"><Icon name="dish" />Menu App</Link>;
}

export function AdminShell({ role, userLabel, nav, context, accountActions, children }: ShellProps) {
  return (
    <div className={`${styles.theme} ${styles.shell}`}>
      <a className="sr-only focus:not-sr-only focus:fixed focus:top-3 focus:left-3 focus:z-10 focus:bg-white focus:p-2" href="#conteudo">
        {copy.skip}
      </a>
      <aside className={styles.sidebar}>
        <div className={styles.identity}>
          <Wordmark />
          <p>{copy.portal[role]}</p>
        </div>
        <nav aria-label={copy.navigation} className={styles.navigation}>
          {nav.map(({ label, href, active }) => (
            <Link key={href} href={href} aria-current={active ? "page" : undefined}>
              {label}{active && <Icon name="arrow" />}
            </Link>
          ))}
        </nav>
      </aside>
      <div className="min-w-0">
        <header className={styles.toolbar}>
          {context}
          <div className="ml-auto flex flex-wrap items-center gap-3 text-sm">
            <span>{userLabel}</span>
            {accountActions}
          </div>
        </header>
        <main id="conteudo" tabIndex={-1} className={styles.main}>{children}</main>
      </div>
    </div>
  );
}

export function PageHeader({ title, description, actions }: {
  title: string; description?: ReactNode; actions?: ReactNode;
}) {
  return (
    <header className="flex flex-wrap items-center justify-between gap-4">
      <div>
        <h1 className={styles.title}>{title}</h1>
        {description && <div className={styles.description}>{description}</div>}
      </div>
      {actions}
    </header>
  );
}

export function Panel({ title, actions, children }: {
  title?: string; actions?: ReactNode; children: ReactNode;
}) {
  return (
    <section className={styles.panel}>
      {(title || actions) && (
        <header className="flex flex-wrap items-center justify-between gap-3">
          {title && <h2 className="text-xl font-semibold tracking-tight">{title}</h2>}
          {actions}
        </header>
      )}
      {children}
    </section>
  );
}

export function Notice({ tone = "info", children }: {
  tone?: "info" | "success" | "error"; children: ReactNode;
}) {
  return (
    <div className={styles.notice} data-tone={tone} role={tone === "error" ? "alert" : "status"}>
      {children}
    </div>
  );
}

export function Field({ label, hint, children }: {
  label: string; hint?: ReactNode; children: ReactNode;
}) {
  return (
    <label className={styles.field}>
      <span>{label}</span>
      {children}
      {hint && <small>{hint}</small>}
    </label>
  );
}
