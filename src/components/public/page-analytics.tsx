"use client";

import { useEffect, useRef } from "react";
import { createBrowserId } from "@/lib/browser-id";

type PageDimensions = { restaurantId: string; unitId?: string; menuId?: string; categoryId?: string; productId?: string };

export function PageAnalytics({ restaurantId, unitId, menuId, categoryId, productId }: PageDimensions) {
  const previous = useRef<string | null>(null);

  useEffect(() => {
    const key = [restaurantId, unitId, menuId, categoryId, productId].join("/");
    if (previous.current === key) return;
    previous.current = key;

    const referrer = document.referrer ? new URL(document.referrer).origin : null;
    const body = JSON.stringify({ id: createBrowserId(), restaurantId, unitId, menuId, categoryId, productId, referrer });
    void fetch("/api/analytics", { method: "POST", headers: { "Content-Type": "application/json" }, body, keepalive: true, credentials: "omit" }).catch(() => {});
  }, [restaurantId, unitId, menuId, categoryId, productId]);

  return null;
}
