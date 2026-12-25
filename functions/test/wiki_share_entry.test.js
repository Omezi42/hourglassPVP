/** 共有リンクの入口(wiki/functions。Architecture.md 10.21節)が、頼んだ形と違う応答を残さないことを確かめる。 */
const test = require("node:test");
const assert = require("node:assert");

const CODE = "12345678";
const DECK = {code: CODE, name: "デッキ", cards: "sand*30"};

/** 上流の応答を1つ決めて `/d/{file}` を開く。返した応答と、残した件数を返す。 */
async function open(file, upstream) {
  const kept = [];
  const cache = {match: async () => undefined, put: async (key) => kept.push(key.url)};
  Object.assign(globalThis, {caches: {default: cache}, fetch: async () => upstream});
  const {onRequestGet} = await import("../../wiki/functions/d/[code].js");
  const response = await onRequestGet({params: {code: file}, request: {url: `https://example.test/d/${file}`}, waitUntil: () => {}});
  return {response, kept: kept.length};
}

const picture = (type) => new Response("x", {headers: {"Content-Type": type}});

test("画像を頼んで画像が返れば、残して返す", async () => {
  const {response, kept} = await open(`${CODE}.jpg`, picture("image/jpeg"));
  assert.deepEqual([response.status, kept], [200, 1]);
  assert.match(response.headers.get("Cache-Control"), /immutable/);
});

test("画像を頼んで JSON が返ったら、残さない", async () => {
  const {response, kept} = await open(`${CODE}.jpg`, Response.json(DECK));
  assert.deepEqual([response.status, response.headers.get("Cache-Control"), kept], [502, "no-store", 0]);
});

test("中身を頼んで JSON が返れば、残して返す", async () => {
  const {response, kept} = await open(`${CODE}.json`, Response.json(DECK));
  assert.deepEqual([response.status, kept], [200, 1]);
  assert.deepEqual(await response.json(), DECK);
});

test("上流が見つからないと返したら、残さない", async () => {
  const {response, kept} = await open(`${CODE}.jpg`, new Response(null, {status: 404}));
  assert.deepEqual([response.status, kept], [404, 0]);
});
