// POST { message, history?: [{role, content}], utc_offset_minutes?, language? }  (JWT del usuario)
// Responde en el idioma de la app (es / en) usando los gastos del propio usuario (RLS) y guarda
// la pregunta y la respuesta en la tabla de mensajes. Devuelve { reply }.
import {
  chat,
  type ChatTurn,
  corsHeaders,
  errorJson,
  json,
  LlmRefusal,
  providerName,
  T,
  userClient,
} from "../_gs/llm.ts";

interface ExpenseRow {
  amount: number | string;
  spent_at: string;
  merchant: string | null;
  note: string | null;
  category_id: string | null;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return errorJson("method_not_allowed", 405);
  const auth = req.headers.get("Authorization");
  if (!auth) return errorJson("unauthorized", 401);

  let body: {
    message?: string;
    history?: ChatTurn[];
    utc_offset_minutes?: number;
    language?: string;
  };
  try {
    body = await req.json();
  } catch {
    return errorJson("invalid_json");
  }
  const message = (body.message ?? "").trim().slice(0, 1000);
  if (!message) return errorJson("empty_message");
  const offset = Number.isFinite(body.utc_offset_minutes) ? Number(body.utc_offset_minutes) : -300;
  const en = body.language === "en";

  const db = userClient(auth);
  const { data: user } = await db.auth.getUser();
  if (!user.user) return errorJson("unauthorized", 401);

  // Fecha local del usuario.
  const local = (d: Date) => new Date(d.getTime() + offset * 60_000);
  const now = local(new Date());
  const from = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() - 2, 1));
  const fromUtc = new Date(from.getTime() - offset * 60_000).toISOString();

  const [{ data: profile }, { data: cats }, { data: rows }] = await Promise.all([
    db.from(T("profiles")).select("full_name, currency").maybeSingle(),
    db.from(T("categories")).select("id, name"),
    db
      .from(T("expenses"))
      .select("amount, spent_at, merchant, note, category_id")
      .gte("spent_at", fromUtc)
      .order("spent_at", { ascending: false })
      .limit(1000),
  ]);
  const catName = new Map((cats ?? []).map((c: { id: string; name: string }) => [c.id, c.name]));
  const expenses = (rows ?? []) as ExpenseRow[];
  const currency = profile?.currency ?? "COP";

  // Totales por mes y categoría (fechas en hora local).
  const months = new Map<string, { total: number; count: number; byCat: Map<string, number> }>();
  for (const e of expenses) {
    const d = local(new Date(e.spent_at));
    const key = d.toISOString().slice(0, 7);
    const m = months.get(key) ?? { total: 0, count: 0, byCat: new Map() };
    const amount = Number(e.amount);
    const cat = catName.get(e.category_id ?? "") ?? "Sin categoría";
    m.total += amount;
    m.count += 1;
    m.byCat.set(cat, (m.byCat.get(cat) ?? 0) + amount);
    months.set(key, m);
  }
  const round = (n: number) => Math.round(n * 100) / 100;
  const summary = [...months.entries()]
    .sort(([a], [b]) => b.localeCompare(a))
    .map(([month, m]) => {
      const cats = [...m.byCat.entries()]
        .sort((a, b) => b[1] - a[1])
        .map(([c, t]) => `${c}: ${round(t)}`)
        .join("; ");
      return `- ${month}: total ${round(m.total)} en ${m.count} gastos (${cats})`;
    })
    .join("\n");
  const recent = expenses
    .slice(0, 40)
    .map((e) => {
      const d = local(new Date(e.spent_at)).toISOString().slice(0, 16).replace("T", " ");
      const cat = catName.get(e.category_id ?? "") ?? "Sin categoría";
      const what = [e.merchant, e.note].filter(Boolean).join(" · ") || "(sin descripción)";
      return `- ${d} | ${round(Number(e.amount))} | ${cat} | ${what}`;
    })
    .join("\n");

  const system =
    "Eres el asistente de GastoSmart, una app para registrar gastos personales. " +
    `Respondes SIEMPRE en ${en ? "inglés (English)" : "español"}, de forma breve (máximo 5 frases o una lista corta), cálida y concreta. ` +
    (en ? "Los nombres de categorías de abajo están en español: tradúcelos al inglés al responder. " : "") +
    "Usa solo los datos de abajo; si algo no está en los datos, dilo. " +
    `Los montos están en ${currency}: escríbelos con separador de miles y la moneda. ` +
    "Puedes dar consejos prácticos de ahorro basados en sus gastos. " +
    "No inventes gastos ni des asesoría de inversión.\n\n" +
    `Hoy es ${now.toISOString().slice(0, 10)}. Usuario: ${profile?.full_name ?? "sin nombre"}.\n` +
    `Categorías: ${[...catName.values()].join(", ") || "ninguna"}.\n\n` +
    `Resumen de los últimos 3 meses:\n${summary || "- Sin gastos registrados."}\n\n` +
    `Últimos gastos (fecha local | monto | categoría | descripción):\n${recent || "- Ninguno."}`;

  const history = (Array.isArray(body.history) ? body.history : [])
    .filter((m) => (m?.role === "user" || m?.role === "assistant") && typeof m.content === "string")
    .slice(-10)
    .map((m) => ({ role: m.role, content: m.content.slice(0, 2000) }));
  // La conversación debe empezar con el usuario.
  while (history.length && history[0].role !== "user") history.shift();

  let reply: string;
  try {
    reply = await chat({ system, messages: [...history, { role: "user", content: message }] });
  } catch (e) {
    if (e instanceof LlmRefusal) {
      reply = en
        ? "I'd rather not answer that. Ask me about your expenses and I'll help."
        : "Prefiero no responder eso. Pregúntame sobre tus gastos y te ayudo.";
    } else {
      console.error("[gs-assistant-chat]", providerName(), e);
      return errorJson("ai_unavailable", 502);
    }
  }
  if (!reply) {
    reply = en
      ? "I don't have an answer for that. Could you ask it another way?"
      : "No tengo una respuesta para eso. ¿Puedes preguntarlo de otra forma?";
  }

  const { error } = await db.from(T("chat_messages")).insert([
    { role: "user", content: message },
    { role: "assistant", content: reply },
  ]);
  if (error) console.error("[gs-assistant-chat] save", error.message);

  return json({ reply });
});
