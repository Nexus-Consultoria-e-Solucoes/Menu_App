import { readFile, writeFile } from "node:fs/promises";
import { randomBytes } from "node:crypto";
import { createClient } from "@supabase/supabase-js";

const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const key = process.env.SUPABASE_SECRET_KEY;
if (!url || !key || !["localhost", "127.0.0.1", "[::1]"].includes(new URL(url).hostname)) {
  throw new Error("Os dados de demonstração só podem ser inseridos no Supabase local.");
}

const db = createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });
const id = (number) => `de000000-0000-4000-8000-${String(number).padStart(12, "0")}`;

async function upsert(table, rows, onConflict = "id") {
  const { error } = await db.from(table).upsert(rows, { onConflict });
  if (error) throw new Error(`${table}: ${error.message}`);
}

async function upload(bucket, path, bytes, contentType) {
  const { error } = await db.storage.from(bucket).upload(path, bytes, { contentType, upsert: true });
  if (error) throw new Error(`${bucket}: ${error.message}`);
}

const restaurants = [
  {
    number: 100, slug: "demo-cantina", name: "Cantina da Praça · Demo", cuisine: "Italiana", cuisineSlug: "italiana",
    palette: "casa-italiana", menu: "Pizzas", category: "Clássicas", product: "Pizza Margherita",
    productSlug: "pizza-margherita", description: "Tomate, mozzarella e manjericão fresco.", image: "pizza.png", price: 4590,
    unitNames: ["Centro", "Jardins"], city: "São Paulo", state: "SP",
  },
  {
    number: 200, slug: "demo-cozinha", name: "Cozinha do Quintal · Demo", cuisine: "Brasileira", cuisineSlug: "brasileira",
    palette: "guia-de-bairro", menu: "Almoço", category: "Pratos da casa", product: "Prato brasileiro",
    productSlug: "prato-brasileiro", description: "Arroz, feijão, frango grelhado e acompanhamentos.", image: "prato-brasileiro.png", price: 3290,
    unitNames: ["Centro"], city: "Belo Horizonte", state: "MG",
  },
  {
    number: 300, slug: "demo-cafe", name: "Café do Atelier · Demo", cuisine: "Cafeteria", cuisineSlug: "cafeteria",
    palette: "cafe-antigo", menu: "Café e doces", category: "Combinados", product: "Café com bolo",
    productSlug: "cafe-com-bolo", description: "Café passado na hora e uma fatia de bolo da casa.", image: "cafe-bolo.png", price: null,
    unitNames: ["Centro"], city: "Curitiba", state: "PR",
  },
];

for (const item of restaurants) {
  const brand = id(item.number);
  const cuisine = id(item.number + 1);
  const menu = id(item.number + 10);
  const category = id(item.number + 11);
  const rootCategory = id(item.number + 12);
  const product = id(item.number + 20);
  const media = id(item.number + 21);

  const original = await readFile(new URL(`../supabase/demo-assets/${item.image}`, import.meta.url));
  const originalPath = `${brand}/demo/${item.image}`;

  await upsert("cuisine_types", { id: cuisine, slug: item.cuisineSlug, name: item.cuisine });
  await upsert("restaurants", {
    id: brand, slug: item.slug, name: item.name, status: "active",
    description: "Estabelecimento fictício para demonstração do Menu App, disponível somente no ambiente local.",
    cover_path: originalPath, theme: { palette: item.palette },
  });
  await upsert("restaurant_cuisines", { restaurant_id: brand, cuisine_type_id: cuisine }, "restaurant_id,cuisine_type_id");
  await upload("restaurant-assets", originalPath, original, "image/png");
  await db.storage.from("restaurant-assets").remove([`${brand}/demo/${item.productSlug}.webp`]);

  await upsert("menus", {
    id: menu, restaurant_id: brand, slug: "cardapio", name: item.menu,
    publication_status: "draft", description: "Cardápio de demonstração.",
  });

  for (const [index, name] of item.unitNames.entries()) {
    const unit = id(item.number + 2 + index);
    await upsert("restaurant_units", {
      id: unit, restaurant_id: brand, slug: name.toLowerCase(), name, status: "active",
      address_line: `Rua Exemplo, ${100 + index * 100}`, city: item.city, state: item.state, time_zone: "America/Sao_Paulo",
    });
    await upsert("unit_menus", { restaurant_id: brand, unit_id: unit, menu_id: menu }, "unit_id,menu_id");
  }

  await upsert("menu_categories", { id: rootCategory, restaurant_id: brand, menu_id: menu, slug: "especialidades", name: "Especialidades" });
  const { data: previousCategory, error: previousError } = await db.from("menu_categories").select("slug").eq("id", category).maybeSingle();
  if (previousError) throw new Error(previousError.message);
  await upsert("menu_categories", { id: category, restaurant_id: brand, menu_id: menu, parent_id: rootCategory, slug: previousCategory?.slug ?? "itens", name: item.category });

  await upsert("products", {
    id: product, restaurant_id: brand, slug: item.productSlug, name: item.product,
    description: item.description, has_prices: item.price !== null, publication_status: "draft",
  });
  await upsert("menu_products", { restaurant_id: brand, menu_id: menu, product_id: product }, "menu_id,product_id");
  await upsert("menu_category_products", { restaurant_id: brand, menu_id: menu, category_id: category, product_id: product }, "category_id,product_id");

  if (item.price !== null) {
    await upsert("product_prices", { id: id(item.number + 22), restaurant_id: brand, product_id: product, amount_minor: item.price });
  }

  if (item.slug === "demo-cantina") {
    for (const [index, variant] of [{ name: "Pequena", price: 3590 }, { name: "Grande", price: 5590 }].entries()) {
      const variantId = id(item.number + 30 + index);
      await upsert("product_variants", { id: variantId, restaurant_id: brand, product_id: product, name: variant.name, sort_order: index });
      await upsert("product_prices", { id: id(item.number + 40 + index), restaurant_id: brand, product_id: product, variant_id: variantId, amount_minor: variant.price });
    }
    await upsert("product_prices", {
      id: id(item.number + 50), restaurant_id: brand, product_id: product,
      menu_id: menu, unit_id: id(item.number + 3), amount_minor: 4890,
    });
  }

  await upload("menu-media-originals", originalPath, original, "image/png");
  await upsert("product_media", {
    id: media, restaurant_id: brand, product_id: product, media_type: "photo", content_type: "image/png",
    storage_path: originalPath, byte_size: original.length, is_cover: true, alt_text: item.product,
  });

  const { error } = await db.from("products").update({ publication_status: "published" }).eq("id", product);
  if (error) throw new Error(`Publicação: ${error.message}`);
  const { data: highlights, error: highlightError } = await db.from("menu_categories").select("id").eq("menu_id", menu).eq("is_highlight", true).single();
  if (highlightError) throw new Error(highlightError.message);
  await upsert("menu_category_products", { restaurant_id: brand, menu_id: menu, category_id: highlights.id, product_id: product }, "category_id,product_id");
  await upsert("menus", { id: menu, restaurant_id: brand, slug: "cardapio", name: item.menu, publication_status: "published", description: "Cardápio de demonstração." });
}

const credentialsFile = new URL("../.env.demo.local", import.meta.url);
let existingCredentials = "";
try {
  existingCredentials = await readFile(credentialsFile, "utf8");
} catch (error) {
  if (error.code !== "ENOENT") throw error;
}

function demoPassword(name) {
  const existing = existingCredentials.split(/\r?\n/).find((line) => line.startsWith(`${name}=`));
  return existing?.slice(name.length + 1) || `Demo!${randomBytes(16).toString("base64url")}`;
}

async function demoUser(email, password, role) {
  const { data: list, error: listError } = await db.auth.admin.listUsers({ page: 1, perPage: 1000 });
  if (listError) throw new Error("Não foi possível consultar as contas locais de demonstração.");
  const existing = list.users.find((user) => user.email === email);
  const result = existing
    ? await db.auth.admin.updateUserById(existing.id, { password, email_confirm: true })
    : await db.auth.admin.createUser({ email, password, email_confirm: true });
  if (result.error || !result.data.user) throw new Error("Não foi possível configurar a conta local de demonstração.");

  const userId = result.data.user.id;
  const { error } = await db.from("profiles").update({ role }).eq("id", userId);
  if (error) throw new Error("Não foi possível configurar as permissões da conta de demonstração.");
  return userId;
}

const superEmail = "superadmin.demo@example.test";
const adminEmail = "admin.demo@example.test";
const superPassword = demoPassword("DEMO_SUPER_ADMIN_PASSWORD");
const adminPassword = demoPassword("DEMO_ADMIN_PASSWORD");
await demoUser(superEmail, superPassword, "super_admin");
const demoAdmin = await demoUser(adminEmail, adminPassword, "admin");
await upsert("restaurant_admins", { user_id: demoAdmin, restaurant_id: id(100), manage_shared_content: true }, "user_id");
await upsert("restaurant_admin_units", { user_id: demoAdmin, restaurant_id: id(100), unit_id: id(102) }, "user_id,unit_id");

await writeFile(credentialsFile, [
  `DEMO_SUPER_ADMIN_EMAIL=${superEmail}`,
  `DEMO_SUPER_ADMIN_PASSWORD=${superPassword}`,
  `DEMO_ADMIN_EMAIL=${adminEmail}`,
  `DEMO_ADMIN_PASSWORD=${adminPassword}`,
  "",
].join("\n"), { encoding: "utf8", mode: 0o600 });

console.log("Dados fictícios de demonstração disponíveis no Supabase local.");
console.log("Credenciais das contas de demonstração: .env.demo.local (ignorado pelo Git).");
