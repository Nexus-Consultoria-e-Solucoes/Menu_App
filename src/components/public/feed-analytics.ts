"use client";

import { useEffect, useRef } from "react";
import { createBrowserId } from "@/lib/browser-id";

type Context = { restaurantId: string; unitId: string; menuId: string };

function send(context: Context, event: Record<string, unknown>) {
  const referrer = document.referrer ? new URL(document.referrer).origin : null;
  void fetch("/api/analytics", { method: "POST", headers: { "Content-Type": "application/json" }, keepalive: true,
    credentials: "omit", body: JSON.stringify({ ...context, referrer, ...event }), }).catch(() => {});
}

export function useFeedAnalytics(context: Context, categoryId: string | null, productId: string | null, direct: boolean) {
  const { restaurantId, unitId, menuId } = context;
  const access = useRef<string | null>(null);
  useEffect(() => {
    const key = `${restaurantId}/${unitId}/${menuId}`;
    if (direct || access.current === key) return;
    access.current = key;
    send({ restaurantId, unitId, menuId }, { id: createBrowserId() });
  }, [restaurantId, unitId, menuId, direct]);

  const category = useRef<string | null>(null);
  useEffect(() => {
    if (direct || category.current === categoryId) return;
    category.current = categoryId;
    if (categoryId) send({ restaurantId, unitId, menuId }, { id: createBrowserId(), feed: true, categoryId });
  }, [restaurantId, unitId, menuId, categoryId, direct]);

  const view = useRef<{ key: string; id: string; total: number } | null>(null);
  useEffect(() => {
    if (!productId) { view.current = null; return; }
    const dimensions = { restaurantId, unitId, menuId };
    const key = `${restaurantId}/${unitId}/${menuId}/${productId}/${direct}`;
    if (view.current?.key !== key) view.current = { key, id: createBrowserId(), total: 0 };
    const current = view.current;
    const event = { id: current.id, ...(direct ? { direct: true } : { feed: true }), productId };
    let start: number | null = document.hidden ? null : performance.now();
    send(dimensions, event);
    function flush() {
      if (start !== null) { current.total += performance.now() - start; start = null; }
      send(dimensions, { ...event, durationMs: Math.round(current.total) });
    }
    function visibility() {
      if (document.hidden) flush();
      else start ??= performance.now();
    }
    function checkpoint() { flush(); if (!document.hidden) start = performance.now(); }
    document.addEventListener("visibilitychange", visibility);
    window.addEventListener("pagehide", flush);
    const interval = window.setInterval(checkpoint, 15000);
    return () => { document.removeEventListener("visibilitychange", visibility); window.removeEventListener("pagehide", flush); clearInterval(interval); flush(); };
  }, [restaurantId, unitId, menuId, productId, direct]);
}
