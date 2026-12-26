(() => {
  const SUPABASE_URL = "https://oqqfqisyvjroeuzusyni.supabase.co";
  const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_gcevF9tTAJ-R2z5YghwL5Q_WZsNdVhM";
  const bar = document.getElementById("z4Announcement");
  if (!bar || !window.supabase?.createClient) return;
  const db = window.supabase.createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY);
  const paint = (row) => {
    const message = String(row?.message || "").trim();
    if (!row?.is_enabled || !message) { bar.classList.remove("is-visible"); return; }
    const first = document.getElementById("z4AnnouncementText");
    const second = document.getElementById("z4AnnouncementTextClone");
    if (first) first.textContent = message;
    if (second) second.textContent = message;
    const speed = Math.max(12, Math.min(60, Number(row.speed_seconds) || 28));
    bar.style.setProperty("--z4-announcement-duration", speed + "s");
    bar.classList.add("is-visible");
  };
  const load = async () => {
    const { data } = await db.from("site_announcement").select("message,is_enabled,speed_seconds,updated_at").eq("id", 1).maybeSingle();
    paint(data);
  };
  load();
  // Keep announcements fresh without requiring a page reload or a new deployment.
  if (typeof db.channel === "function") {
    db.channel("z4-site-announcement")
      .on("postgres_changes", { event: "*", schema: "public", table: "site_announcement", filter: "id=eq.1" }, load)
      .subscribe();
  }
  window.setInterval(load, 60000);
})();
