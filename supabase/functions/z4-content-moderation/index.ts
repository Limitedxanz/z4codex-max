// Z4 CODEX Content Moderation
// Deploy as: z4-content-moderation
// Required secret: OPENAI_API_KEY
// Supabase Edge Runtime provides SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY.
// Never expose service-role or OpenAI keys in browser code.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
type Decision = "passed" | "review" | "blocked";
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), {
  status,
  headers: { ...corsHeaders, "Content-Type": "application/json" },
});
const normalize = (value: string) => value.toLocaleLowerCase().normalize("NFKC").replace(/[\s\p{P}\p{S}_]+/gu, "");
const decision = (value: Decision, reason: string, extra: Record<string, unknown> = {}) =>
  json({ success: true, decision: value, reason, ...extra });

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const openAiKey = Deno.env.get("OPENAI_API_KEY");
    if (!supabaseUrl || !serviceKey) return json({ error: "Supabase Edge Runtime secrets are unavailable" }, 503);
    if (!openAiKey) return json({ error: "OPENAI_API_KEY is not configured" }, 503);

    let body: { text?: unknown; images?: unknown };
    try { body = await req.json(); } catch { return json({ error: "Invalid JSON body" }, 400); }
    const text = typeof body.text === "string" ? body.text.trim() : "";
    const images = Array.isArray(body.images) ? body.images : [];
    if (!text && images.length === 0) return json({ error: "Please provide text or images" }, 400);
    if (text.length > 5000) return json({ error: "Text exceeds 5000 characters" }, 413);
    if (images.length > 5) return json({ error: "Maximum 5 images per request" }, 400);

    const db = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
    const [{ data: words, error: wordsError }, { data: settings, error: settingsError }] = await Promise.all([
      db.from("moderation_words").select("term,severity,is_active,match_variants").eq("is_active", true),
      db.from("moderation_settings").select("text_filter_enabled,image_filter_enabled,strictness,manual_review_enabled").eq("id", true).maybeSingle(),
    ]);
    if (wordsError || settingsError) {
      console.error("Moderation settings lookup failed", wordsError || settingsError);
      return json({ error: "Unable to load moderation settings. Run the moderation SQL migration first." }, 503);
    }
    const textEnabled = settings?.text_filter_enabled !== false;
    const imageEnabled = settings?.image_filter_enabled !== false;
    const manualReview = settings?.manual_review_enabled !== false;

    // Admin-editable custom word list; normalize punctuation and spacing when match_variants is enabled.
    if (textEnabled && text) {
      const normalizedText = normalize(text);
      for (const word of words || []) {
        const term = String(word.term || "");
        if (!term.trim()) continue;
        const matched = word.match_variants === false
          ? text.toLocaleLowerCase().includes(term.toLocaleLowerCase())
          : normalizedText.includes(normalize(term));
        if (matched) {
          if (word.severity === "review" && manualReview) return decision("review", "พบข้อความในรายการที่ต้องให้ Admin ตรวจสอบ");
          return decision("blocked", "ข้อความมีคำที่ไม่อนุญาต กรุณาแก้ไขก่อนส่ง");
        }
      }
    }

    const moderationInput: Array<Record<string, unknown>> = [];
    if (textEnabled && text) moderationInput.push({ type: "text", text });
    if (imageEnabled) {
      const pattern = /^data:image\/(jpeg|png|webp|gif);base64,([A-Za-z0-9+/=\r\n]+)$/i;
      for (const image of images) {
        if (typeof image !== "string") return json({ error: "Invalid image format" }, 400);
        const match = image.match(pattern);
        if (!match) return json({ error: "Only JPG, PNG, WEBP and GIF images are supported" }, 400);
        if (Math.floor(match[2].replace(/\s/g, "").length * 0.75) > 5 * 1024 * 1024) {
          return json({ error: "Each image must be 5 MB or smaller" }, 413);
        }
        moderationInput.push({ type: "image_url", image_url: { url: image.replace(/\s/g, "") } });
      }
    }
    if (moderationInput.length === 0) return decision("passed", "การตรวจสอบเนื้อหาถูกปิดใช้งานโดยผู้ดูแล");

    const response = await fetch("https://api.openai.com/v1/moderations", {
      method: "POST",
      headers: { Authorization: `Bearer ${openAiKey}`, "Content-Type": "application/json" },
      body: JSON.stringify({ model: "omni-moderation-latest", input: moderationInput }),
    });
    const result = await response.json();
    if (!response.ok) {
      console.error("OpenAI Moderation API error", result);
      return json({ error: "Moderation service failed", detail: result?.error?.message || response.statusText }, 502);
    }
    const results = Array.isArray(result.results) ? result.results : [];
    if (!results.length) return json({ error: "No moderation result returned" }, 502);

    const flaggedCategories = new Set<string>();
    let anyFlagged = false;
    for (const item of results) {
      if (item?.flagged) anyFlagged = true;
      for (const [category, flagged] of Object.entries(item?.categories || {})) {
        if (flagged === true) flaggedCategories.add(category);
      }
    }
    const hardBlock = ["sexual", "sexual/minors", "violence", "violence/graphic", "illicit", "illicit/violent"];
    const reviewOnly = ["harassment", "harassment/threatening", "hate", "hate/threatening", "self-harm", "self-harm/intent", "self-harm/instructions"];
    const hasHardBlock = hardBlock.some((category) => flaggedCategories.has(category));
    const hasReview = reviewOnly.some((category) => flaggedCategories.has(category));
    const diagnostics = {
      categories: Object.fromEntries([...flaggedCategories].map((category) => [category, true])),
      model: result.model || "omni-moderation-latest",
    };

    if (hasHardBlock) return decision("blocked", "ตรวจพบเนื้อหาที่ไม่อนุญาต กรุณาเปลี่ยนข้อความหรือรูปภาพก่อนส่ง", diagnostics);
    if (hasReview || anyFlagged) {
      if (manualReview) return decision("review", "พบเนื้อหาที่อาจไม่เหมาะสม จึงส่งให้ Admin ตรวจสอบก่อนอนุมัติ", diagnostics);
      return decision("blocked", "เนื้อหาไม่ผ่านเกณฑ์การตรวจสอบ กรุณาแก้ไขก่อนส่ง", diagnostics);
    }
    return decision("passed", "ผ่านการตรวจสอบเนื้อหา", diagnostics);
  } catch (error) {
    console.error("Z4 moderation error", error);
    return json({ error: "Unable to complete moderation request" }, 500);
  }
});
