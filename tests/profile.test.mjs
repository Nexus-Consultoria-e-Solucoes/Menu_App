import assert from "node:assert/strict";
import test from "node:test";
import { formCoordinates } from "../src/lib/admin/forms.ts";

function coordinates(latitude, longitude) {
  const data = new FormData();
  data.set("latitude", latitude);
  data.set("longitude", longitude);
  return data;
}

test("coordenadas opcionais aceitam casas decimais e campos vazios", () => {
  assert.deepEqual(formCoordinates(coordinates("-23,55052", "-46.633308")), {
    latitude: -23.55052,
    longitude: -46.633308,
  });
  assert.deepEqual(formCoordinates(coordinates("", "")), { latitude: null, longitude: null });
});

test("coordenadas incompletas e fora dos limites geográficos são rejeitadas", () => {
  for (const [latitude, longitude] of [["", "-46"], ["91", "0"], ["0", "-181"], ["abc", "0"]]) {
    assert.throws(() => formCoordinates(coordinates(latitude, longitude)), /latitude e longitude válidas/);
  }
});
