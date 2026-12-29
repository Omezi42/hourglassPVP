// Pages Functions の共通部品(Architecture.md 10.21節)。

export const SITE_NAME = "砂時計アリーナ図鑑";

// 共有リンクの中身は変わらないため、Cloudflare のキャッシュへ長く残す。
const CACHE_SECONDS = 365 * 24 * 60 * 60;

/**
 * 上流(Cloud Functions)の応答をキャッシュして返す。成功していて、頼んだ形の応答だけを残す
 * (画像の形を知らない版の関数は、画像の代わりに JSON を成功として返す。残すと、関数を新しくした後もそれを返し続ける)。
 */
export async function fetchCached(context, url, format) {
  const cache = caches.default;
  const key = new Request(url);
  const hit = await cache.match(key);
  if (hit) return hit;
  const upstream = await fetch(url);
  if (!upstream.ok) return new Response(null, {status: upstream.status});
  const type = upstream.headers.get("Content-Type") ?? "";
  if (!type.startsWith(format === "json" ? "application/json" : "image/")) return new Response(null, {status: 502, headers: {"Cache-Control": "no-store"}});
  const response = new Response(upstream.body, upstream);
  response.headers.set("Cache-Control", `public, max-age=${CACHE_SECONDS}, immutable`);
  context.waitUntil(cache.put(key, response.clone()));
  return response;
}

export function escapeHtml(text) {
  return String(text).replace(/[&<>"']/g, (ch) => `&#${ch.charCodeAt(0)};`);
}
