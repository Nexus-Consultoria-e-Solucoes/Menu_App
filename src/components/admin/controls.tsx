"use client";

import { useState, type ReactNode } from "react";
import { useFormStatus } from "react-dom";
import { Icon } from "@/components/public/illustrations";
import { copy } from "./copy";
import styles from "./admin.module.css";

export function SubmitButton({ children, disabled }: { children: ReactNode; disabled?: boolean }) {
  const { pending } = useFormStatus();
  return (
    <button type="submit" className={styles.submit} disabled={disabled || pending} aria-busy={pending}>
      {pending ? copy.pending : children}
    </button>
  );
}

type TableProps = {
  caption: string;
  columns: readonly string[];
  rows: readonly { id: string; search: string; cells: readonly ReactNode[] }[];
  empty?: ReactNode;
};

function normalize(value: string) {
  return value.trim().toLocaleLowerCase("pt-BR").normalize("NFD").replace(/[\u0300-\u036f]/g, "");
}

export function DataTable({ caption, columns, rows, empty = copy.empty }: TableProps) {
  const [query, setQuery] = useState("");
  const term = normalize(query);
  const visible = term ? rows.filter(row => normalize(row.search).includes(term)) : rows;

  if (!rows.length) return <div role="status" className={styles.empty}>{empty}</div>;

  return (
    <div className="min-w-0 space-y-3">
      <div className="flex flex-wrap items-center gap-3">
        <label className={styles.search}>
          <Icon name="search" />
          <input type="search" value={query} onChange={event => setQuery(event.target.value)}
            placeholder={copy.filter} aria-label={`${copy.filter} ${caption}`} />
        </label>
        {query && <button type="button" className={styles.clear} onClick={() => setQuery("")}>{copy.clear}</button>}
        <span role="status" className="ml-auto text-sm tabular-nums">{caption} ({visible.length})</span>
      </div>
      {visible.length ? (
        <div role="region" aria-label={caption} tabIndex={0} className="overflow-x-auto p-1">
          <table className={styles.table}>
            <caption className="sr-only">{caption}</caption>
            <thead><tr>{columns.map(column => <th key={column} scope="col">{column}</th>)}</tr></thead>
            <tbody>
              {visible.map(row => (
                <tr key={row.id}>
                  {row.cells.map((cell, index) => <td key={columns[index]}>{cell}</td>)}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : <p className={styles.empty}>{copy.noResults}</p>}
    </div>
  );
}
