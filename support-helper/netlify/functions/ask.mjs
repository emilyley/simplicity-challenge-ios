// Ask Simplified: Netlify Function (POST /.netlify/functions/ask)
// Body: { messages: [{ role: "user" | "assistant", content: string }, ...] }
// Reply: { reply: string, handoff: boolean }
import Anthropic from "@anthropic-ai/sdk";
import { SYSTEM_PROMPT } from "./knowledge.mjs";

const MODEL = process.env.CLAUDE_MODEL || "claude-opus-5-5";
const MAX_TURNS = 16;          // messages kept from the chat
const MAX_CHARS = 1500;        // per customer message
// Sites allowed to show the chat. Override with the ALLOWED_ORIGINS env var.
const DEFAULT_ORIGINS = "https://emilyley.com,https://www.emilyley.com,https://ask-simplified.netlify.app";
const RATE_LIMIT = 30;         // requests per IP per 10 minutes (best effort, per warm instance)
const SORRY =
  "Sorry, I'm having trouble right now. Tap \"Email our team\" below and a real person will help.";

const client = new Anthropic(); // reads ANTHROPIC_API_KEY
const hits = new Map();

function allowedOrigin(origin) {
  const list = (process.env.ALLOWED_ORIGINS || DEFAULT_ORIGINS).split(",").map((s) => s.trim()).filter(Boolean);
  return list.includes(origin) ? origin : null;
}

function rateLimited(ip) {
  const now = Date.now();
  const recent = (hits.get(ip) || []).filter((t) => now - t < 10 * 60 * 1000);
  recent.push(now);
  hits.set(ip, recent);
  return recent.length > RATE_LIMIT;
}

export function cleanMessages(raw) {
  if (!Array.isArray(raw)) return null;
  const msgs = raw
    .filter((m) => m && (m.role === "user" || m.role === "assistant") && typeof m.content === "string")
    .map((m) => ({ role: m.role, content: m.content.slice(0, MAX_CHARS).trim() }))
    .filter((m) => m.content.length > 0)
    .slice(-MAX_TURNS);
  while (msgs.length && msgs[0].role !== "user") msgs.shift(); // must start with the customer
  // merge accidental back-to-back same-role messages
  const merged = [];
  for (const m of msgs) {
    const last = merged[merged.length - 1];
    if (last && last.role === m.role) last.content += "\n\n" + m.content;
    else merged.push({ ...m });
  }
  if (!merged.length || merged[merged.length - 1].role !== "user") return null;
  return merged;
}

export function parseReply(text) {
  const handoff = text.includes("[[HANDOFF]]");
  const reply = text.replace(/\[\[HANDOFF\]\]/g, "").trim();
  return { reply, handoff };
}

function json(status, body, origin) {
  const headers = { "Content-Type": "application/json", "Cache-Control": "no-store" };
  if (origin) {
    headers["Access-Control-Allow-Origin"] = origin;
    headers["Access-Control-Allow-Methods"] = "POST, OPTIONS";
    headers["Access-Control-Allow-Headers"] = "Content-Type";
    headers["Vary"] = "Origin";
  }
  return new Response(status === 204 ? null : JSON.stringify(body), { status, headers });
}

export default async (req, context) => {
  const origin = allowedOrigin(req.headers.get("origin") || "");
  if (req.method === "OPTIONS") return json(204, null, origin);
  if (req.method !== "POST") return json(405, { error: "POST only" }, origin);
  if (!origin) return json(403, { error: "Not allowed from this site" }, null);

  const ip = context?.ip || req.headers.get("x-nf-client-connection-ip") || "unknown";
  if (rateLimited(ip)) {
    return json(429, { reply: "You've sent a lot of questions! Take a breather, or tap \"Email our team\" below.", handoff: true }, origin);
  }

  let body;
  try { body = await req.json(); } catch { return json(400, { error: "Bad JSON" }, origin); }
  const messages = cleanMessages(body?.messages);
  if (!messages) return json(400, { error: "No question" }, origin);

  try {
    const response = await client.beta.messages.create({
      model: MODEL,
      max_tokens: 2000,
      // The FAQ never changes between requests, so it's cached: much cheaper after the first chat.
      system: [{ type: "text", text: SYSTEM_PROMPT, cache_control: { type: "ephemeral" } }],
      messages,
      output_config: { effort: "low" },
      // If Claude's safety check declines a harmless question, retry on a fallback model automatically.
      ...(MODEL.startsWith("claude-opus") || MODEL.startsWith("claude-sonnet") || MODEL.startsWith("claude-fable")
        ? { betas: ["server-side-fallback-2026-07-01"], fallbacks: "default" }
        : {}),
    });

    if (response.stop_reason === "refusal") return json(200, { reply: SORRY, handoff: true }, origin);
    const text = response.content.filter((b) => b.type === "text").map((b) => b.text).join("\n").trim();
    if (!text) return json(200, { reply: SORRY, handoff: true }, origin);
    return json(200, parseReply(text), origin);
  } catch (err) {
    if (err instanceof Anthropic.RateLimitError) console.error("Claude rate limit", err.status);
    else if (err instanceof Anthropic.APIError) console.error("Claude API error", err.status, err.message);
    else console.error("Ask Simplified error", err);
    return json(200, { reply: SORRY, handoff: true }, origin);
  }
};
