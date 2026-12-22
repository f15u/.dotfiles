let raw = "";
process.stdin.on("data", (c) => (raw += c));
process.stdin.on("end", () => {
  let d = {};
  try {
    d = JSON.parse(raw);
  } catch {}
  const parts = [];
  const model = d.model?.display_name || d.model?.id;
  if (model) parts.push(model);
  const ctx = d.context_window?.used_percentage;
  if (typeof ctx === "number") parts.push(`ctx ${Math.round(ctx)}%`);
  const left = (ts) => {
    const s = Math.max(0, Math.floor(ts - Date.now() / 1000));
    const dd = Math.floor(s / 86400);
    const h = Math.floor((s % 86400) / 3600);
    const m = Math.floor((s % 3600) / 60);
    return dd ? `${dd}d${h}h` : h ? `${h}h${m}m` : `${m}m`;
  };
  const lim = (label, w) => {
    if (!w || typeof w.resets_at !== "number") return;
    const pct =
      typeof w.used_percentage === "number"
        ? ` ${Math.round(w.used_percentage)}%`
        : "";
    parts.push(`${label}${pct} ${left(w.resets_at)}`);
  };
  lim("5h", d.rate_limits?.five_hour);
  lim("7d", d.rate_limits?.seven_day);
  process.stdout.write(parts.join(" | "));
});
