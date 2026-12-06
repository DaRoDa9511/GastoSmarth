// POST { path }  (JWT del usuario)
// Lee la foto de un recibo ya subida al bucket de recibos y devuelve
// { merchant, date, total, category_id }. Cualquier campo puede venir null.
import {
  corsHeaders,
  errorJson,
  extractJson,
  json,
  LlmRefusal,
  providerName,
  T,
  toBase64,
  userClient,
} from "../_gs/llm.ts";

const BUCKET = Deno.env.get("GS_RECEIPTS_BUCKET") ?? "gs-receipts";

const MEDIA_TYPES: Record<string, string> = {
  jpg: "image/jpeg",
  jpeg: "image/jpeg",
  png: "image/png",
  webp: "image/webp",
};

interface Extracted {
  merchant: string | null;
  date: string | null;
  total: number | null;
  category: string;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return errorJson("method_not_allowed", 405);
  const auth = req.headers.get("Authorization");
  if (!auth) return errorJson("unauthorized", 401);

  let body: { path?: string };
  try {
    body = await req.json();
  } catch {
    return errorJson("invalid_json");
  }
  const path = body.path ?? "";
  const ext = path.split(".").pop()?.toLowerCase() ?? "";
  if (!path || !MEDIA_TYPES[ext]) return errorJson("invalid_path");

  const db = userClient(auth);
  const { data: user } = await db.auth.getUser();
  if (!user.user) return errorJson("unauthorized", 401);
  // Solo se leen fotos de la carpeta del propio usuario (también lo exige RLS).
  if (!path.startsWith(`${user.user.id}/`)) return errorJson("forbidden", 403);

  const [{ data: file, error: fileError }, { data: cats }] = await Promise.all([
    db.storage.from(BUCKET).download(path),
    db.from(T("categories")).select("id, name").order("name"),
  ]);
  if (fileError || !file) return errorJson("receipt_not_found", 404);
  const categories = (cats ?? []) as { id: string; name: string }[];
  const names = categories.map((c) => c.name);
  if (!names.includes("Otros")) names.push("Otros");

  const today = new Date().toISOString().slice(0, 10);
  const schema = {
    type: "object",
    properties: {
      merchant: { type: ["string", "null"], description: "Nombre del comercio" },
      date: { type: ["string", "null"], description: "Fecha de la compra, YYYY-MM-DD" },
      total: { type: ["number", "null"], description: "Total pagado" },
      category: { type: "string", enum: names },
    },
    required: ["merchant", "date", "total", "category"],
    additionalProperties: false,
  };

  let result: Extracted;
  try {
    result = await extractJson<Extracted>({
      system:
        "Lees fotos de recibos y facturas de compras en Latinoamérica. " +
        "Devuelves solo los datos que se ven en la imagen; si un dato no se ve, usa null.",
      prompt:
        `Hoy es ${today}. Extrae del recibo:\n` +
        "- merchant: el nombre del comercio, tal como aparece (sin NIT ni dirección).\n" +
        "- date: la fecha de la compra en formato YYYY-MM-DD. En Latinoamérica las fechas " +
        "se escriben día/mes/año: 04/12/2026 es el 4 de diciembre de 2026 (2026-12-04), " +
        "nunca el 12 de abril. Una compra no puede tener fecha futura.\n" +
        "- total: el TOTAL final pagado, como número sin símbolo de moneda. " +
        "En recibos latinos el punto suele separar miles (12.500 = 12500) y la coma los decimales.\n" +
        `- category: la que mejor describa la compra entre: ${names.join(", ")}. ` +
        "Si ninguna encaja, usa Otros.\n" +
        "Si la imagen no es un recibo, devuelve merchant, date y total en null y category Otros.",
      image: { mediaType: MEDIA_TYPES[ext], base64: toBase64(new Uint8Array(await file.arrayBuffer())) },
      schema,
    });
  } catch (e) {
    if (e instanceof LlmRefusal) return errorJson("ai_refused", 422);
    console.error("[gs-scan-receipt]", providerName(), e);
    return errorJson("ai_unavailable", 502);
  }

  const total =
    typeof result.total === "number" && Number.isFinite(result.total) && result.total > 0
      ? Math.round(result.total * 100) / 100
      : null;
  const date = result.date && /^\d{4}-\d{2}-\d{2}$/.test(result.date) ? result.date : null;
  const category =
    categories.find((c) => c.name === result.category) ??
    categories.find((c) => c.name === "Otros") ??
    null;

  return json({
    merchant: result.merchant?.trim() || null,
    date,
    total,
    category_id: category?.id ?? null,
    ai: providerName(),
  });
});
