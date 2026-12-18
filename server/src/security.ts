export function parseCorsOrigins(raw: string, nodeEnv: string): string[] {
  const origins = [...new Set(raw.split(",").map(value => value.trim()).filter(Boolean))];
  if (!origins.length) throw new Error("CORS_ORIGIN must contain at least one explicit origin");
  for (const origin of origins) {
    if (origin === "*") throw new Error("Wildcard CORS is not allowed");
    let parsed: URL;
    try { parsed = new URL(origin); } catch { throw new Error("Invalid CORS origin: " + origin); }
    if (parsed.origin !== origin || parsed.username || parsed.password || parsed.pathname !== "/" || parsed.search || parsed.hash) throw new Error("CORS entries must be plain origins");
    const localHttp = nodeEnv !== "production" && parsed.protocol === "http:" && ["localhost", "127.0.0.1"].includes(parsed.hostname);
    if (parsed.protocol !== "https:" && !localHttp) throw new Error("HTTPS is required for non-local CORS origins");
  }
  return origins;
}

export function isHttpsUrl(value: string): boolean {
  try { const url = new URL(value); return url.protocol === "https:" && Boolean(url.hostname) && !url.username && !url.password; }
  catch { return false; }
}
