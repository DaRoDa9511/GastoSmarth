// Cliente de IA de GastoSmart para las Edge Functions.
// Proveedor: LLM_PROVIDER=gemini|claude. Sin esa variable se usa Gemini si
// existe GEMINI_API_KEY; si no, Claude con ANTHROPIC_API_KEY.
import Anthropic from "@anthropic-ai/sdk";
import { createClient } from "@supabase/supabase-js";

const env = (k: string) => Deno.env.get(k);

export const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

export const errorJson = (code: string, status = 400) => json({ error: code }, status);

/** Cliente de Supabase que actúa como el usuario (aplica RLS). */
export function userClient(authHeader: string) {
  return createClient(env("SUPABASE_URL")!, env("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false },
  });
}

/** Prefijo de las tablas (gs_ en el proyecto compartido). */
export const T = (name: string) => `${env("GS_TABLE_PREFIX") ?? "gs_"}${name}`;

export interface ImageInput {
  mediaType: string;
  base64: string;
}

export interface ChatTurn {
  role: "user" | "assistant";
  content: string;
}

export class LlmRefusal extends Error {}

function provider(): "gemini" | "claude" {
  const chosen = env("LLM_PROVIDER");
  if (chosen === "gemini" || chosen === "claude") return chosen;
  return env("GEMINI_API_KEY") ? "gemini" : "claude";
}

export function providerName(): string {
  return provider() === "gemini"
    ? `gemini:${env("GEMINI_MODEL") || "gemini-3.5-flash-lite"}`
    : `claude:${env("CLAUDE_MODEL") || "claude-opus-5-5"}`;
}

// ── Gemini (REST generateContent) ─────────────────────────────────────
async function gemini(body: Record<string, unknown>): Promise<string> {
  const key = env("GEMINI_API_KEY");
  if (!key) throw new Error("GEMINI_API_KEY is not set");
  const model = env("GEMINI_MODEL") || "gemini-3.5-flash-lite";
  const res = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-goog-api-key": key },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(40_000),
    },
  );
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    throw new Error(`gemini_error: ${data?.error?.message ?? res.status}`);
  }
  if (data?.promptFeedback?.blockReason) throw new LlmRefusal("blocked");
  const cand = data?.candidates?.[0];
  if (!cand || ["SAFETY", "PROHIBITED_CONTENT", "BLOCKLIST", "SPII"].includes(cand.finishReason)) {
    throw new LlmRefusal("blocked");
  }
  const text = (cand.content?.parts ?? [])
    .filter((p: { text?: string; thought?: boolean }) => typeof p.text === "string" && !p.thought)
    .map((p: { text: string }) => p.text)
    .join("");
  return text;
}

/** Convierte JSON Schema al subconjunto OpenAPI que acepta Gemini. */
function toGeminiSchema(schema: Record<string, unknown>): Record<string, unknown> {
  const out: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(schema)) {
    if (k === "additionalProperties") continue;
    if (k === "type" && Array.isArray(v)) {
      const types = v.filter((t) => t !== "null");
      out.type = types[0] ?? "string";
      if (types.length !== v.length) out.nullable = true;
    } else if (k === "properties" && v && typeof v === "object") {
      out.properties = Object.fromEntries(
        Object.entries(v as Record<string, Record<string, unknown>>).map(([p, s]) => [
          p,
          toGeminiSchema(s),
        ]),
      );
    } else {
      out[k] = v;
    }
  }
  return out;
}

// ── Claude (SDK oficial) ──────────────────────────────────────────────
let anthropic: Anthropic | null = null;
function claudeClient(): Anthropic {
  const key = env("ANTHROPIC_API_KEY");
  if (!key) throw new Error("ANTHROPIC_API_KEY is not set");
  anthropic ??= new Anthropic({ apiKey: key, maxRetries: 1, timeout: 45_000 });
  return anthropic;
}

let claudeFallbacks = env("CLAUDE_FALLBACKS") !== "off";

async function claude(params: Record<string, unknown>): Promise<string> {
  const client = claudeClient();
  const body = { model: env("CLAUDE_MODEL") || "claude-opus-5-5", ...params };
  let res;
  try {
    res = claudeFallbacks
      ? await client.beta.messages.create({
          ...body,
          betas: ["server-side-fallback-2026-07-01"],
          fallbacks: "default",
        } as never)
      : await client.messages.create(body as never);
  } catch (e) {
    // Si la cuenta no admite el beta de fallbacks, se reintenta sin él.
    if (claudeFallbacks && e instanceof Anthropic.BadRequestError && /fallback|beta/i.test(e.message)) {
      claudeFallbacks = false;
      return claude(params);
    }
    throw e;
  }
  const msg = res as unknown as { stop_reason: string | null; content: { type: string; text?: string }[] };
  if (msg.stop_reason === "refusal") throw new LlmRefusal("refusal");
  return msg.content
    .filter((b) => b.type === "text")
    .map((b) => b.text ?? "")
    .join("");
}

/** Pide un objeto JSON que cumpla `schema`, a partir de una imagen y un texto. */
export async function extractJson<T>(opts: {
  system: string;
  prompt: string;
  image: ImageInput;
  schema: Record<string, unknown>;
}): Promise<T> {
  const text =
    provider() === "gemini"
      ? await gemini({
          systemInstruction: { parts: [{ text: opts.system }] },
          contents: [
            {
              role: "user",
              parts: [
                { inlineData: { mimeType: opts.image.mediaType, data: opts.image.base64 } },
                { text: opts.prompt },
              ],
            },
          ],
          generationConfig: {
            temperature: 0,
            maxOutputTokens: 1024,
            responseMimeType: "application/json",
            responseSchema: toGeminiSchema(opts.schema),
          },
        })
      : await claude({
          max_tokens: 4096,
          system: opts.system,
          output_config: { effort: "low", format: { type: "json_schema", schema: opts.schema } },
          messages: [
            {
              role: "user",
              content: [
                {
                  type: "image",
                  source: { type: "base64", media_type: opts.image.mediaType, data: opts.image.base64 },
                },
                { type: "text", text: opts.prompt },
              ],
            },
          ],
        });
  return JSON.parse(text) as T;
}

/** Respuesta de texto para una conversación. */
export async function chat(opts: { system: string; messages: ChatTurn[] }): Promise<string> {
  const text =
    provider() === "gemini"
      ? await gemini({
          systemInstruction: { parts: [{ text: opts.system }] },
          contents: opts.messages.map((m) => ({
            role: m.role === "assistant" ? "model" : "user",
            parts: [{ text: m.content }],
          })),
          generationConfig: { temperature: 0.4, maxOutputTokens: 1024 },
        })
      : await claude({
          max_tokens: 4096,
          system: opts.system,
          output_config: { effort: "low" },
          messages: opts.messages,
        });
  return text.trim();
}

/** Base64 de bytes grandes sin desbordar la pila. */
export function toBase64(bytes: Uint8Array): string {
  let bin = "";
  const chunk = 0x8000;
  for (let i = 0; i < bytes.length; i += chunk) {
    bin += String.fromCharCode(...bytes.subarray(i, i + chunk));
  }
  return btoa(bin);
}
