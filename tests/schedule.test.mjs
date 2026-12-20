import test from "node:test";
import assert from "node:assert/strict";
import { menuIsAvailable } from "../src/lib/menu/schedule.ts";

const timeZone = "America/Sao_Paulo";

test("cardápio sem programação está sempre disponível", () => {
  assert.equal(menuIsAvailable([], timeZone, new Date("2026-12-21T01:00:00Z")), true);
});

test("horário que atravessa a meia-noite termina no dia seguinte", () => {
  const periods = [{ day_of_week: 6, opens_at: "20:00", closes_at: "02:00" }];
  assert.equal(menuIsAvailable(periods, timeZone, new Date("2026-12-20T03:30:00Z")), true);
  assert.equal(menuIsAvailable(periods, timeZone, new Date("2026-12-20T05:00:00Z")), false);
});

test("abertura e fechamento iguais representam vinte e quatro horas", () => {
  const periods = [{ day_of_week: 6, opens_at: "10:00", closes_at: "10:00" }];
  assert.equal(menuIsAvailable(periods, timeZone, new Date("2026-12-19T12:59:00Z")), false);
  assert.equal(menuIsAvailable(periods, timeZone, new Date("2026-12-19T13:00:00Z")), true);
  assert.equal(menuIsAvailable(periods, timeZone, new Date("2026-12-20T12:59:00Z")), true);
  assert.equal(menuIsAvailable(periods, timeZone, new Date("2026-12-20T13:00:00Z")), false);
});
