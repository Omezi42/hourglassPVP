// 実行: firebase emulators:exec --only firestore --project demo-test "node tools/firestore_rules_test.js"
// stats/ のルールを Firestore エミュレーター(demo プロジェクト)で確かめる。本番には触れない。
const BASE = "http://127.0.0.1:8080/v1/projects/demo-test/databases/(default)/documents";
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
const token = (uid) => `${b64({alg: "none", typ: "JWT"})}.${b64({
  iss: "https://securetoken.google.com/demo-test", aud: "demo-test", sub: uid, user_id: uid,
  iat: Math.floor(Date.now() / 1000), exp: Math.floor(Date.now() / 1000) + 3600,
  firebase: {sign_in_provider: "anonymous"},
})}.`;

function enc(v) {
  if (typeof v === "number") return Number.isInteger(v) ? {integerValue: String(v)} : {doubleValue: v};
  if (typeof v === "string") return {stringValue: v};
  const fields = {};
  for (const [k, x] of Object.entries(v)) fields[k] = enc(x);
  return {mapValue: {fields}};
}
const fields = (o) => enc(o).mapValue.fields;

async function patch(path, data, auth, mask = Object.keys(data)) {
  const q = mask.map((m) => `updateMask.fieldPaths=${m}`).join("&");
  const res = await fetch(`${BASE}/${path}?${q}`, {
    method: "PATCH",
    headers: {"Content-Type": "application/json", Authorization: `Bearer ${auth}`},
    body: JSON.stringify({fields: fields(data)}),
  });
  return res.status === 200;
}
async function del(path, auth) {
  const res = await fetch(`${BASE}/${path}`, {method: "DELETE", headers: {Authorization: `Bearer ${auth}`}});
  return res.status === 200;
}

let failed = 0;
function expect(name, actual, wanted) {
  const ok = actual === wanted;
  if (!ok) failed += 1;
  console.log(`${ok ? "ok  " : "FAIL"} ${name} (${actual ? "allowed" : "denied"})`);
}

(async () => {
  const me = token("uid-me");
  expect("funnel create", await patch("stats/funnel",
      {days: {d20261201: {launch: 1}}, portals: {unityroom: {d20261201: {launch: 1}}}, updated_at: 1}, me), true);
  expect("funnel add a day", await patch("stats/funnel",
      {days: {d20261201: {launch: 1}, d20261202: {launch: 1}},
        portals: {unityroom: {d20261201: {launch: 1}}}, updated_at: 2}, me), true);
  expect("funnel drop a day", await patch("stats/funnel",
      {days: {d20261202: {launch: 1}}, portals: {unityroom: {}}, updated_at: 3}, me), false);
  expect("funnel drop a portal", await patch("stats/funnel",
      {days: {d20261201: {launch: 1}, d20261202: {launch: 2}}, portals: {}, updated_at: 3}, me), false);
  expect("funnel unknown field", await patch("stats/funnel", {junk: 1}, me), false);
  expect("funnel delete", await del("stats/funnel", me), false);
  expect("other stats doc", await patch("stats/other", {days: {}, updated_at: 1}, me), false);
  expect("signed out", await patch("stats/funnel", {updated_at: 9}, "none"), false);

  expect("global create", await patch("stats/global",
      {counts: {games: 1}, cards: {sand: {g: 1, w: 1}}, updated_at: 1}, me), true);
  expect("global +1 game", await patch("stats/global",
      {counts: {games: 2}, cards: {sand: {g: 2, w: 1}, king: {g: 1, w: 0}}, updated_at: 2}, me), true);
  expect("global +5 games", await patch("stats/global",
      {counts: {games: 7}, cards: {sand: {g: 2, w: 1}, king: {g: 1, w: 0}}, updated_at: 3}, me), false);
  expect("global drop a card", await patch("stats/global",
      {counts: {games: 3}, cards: {sand: {g: 3, w: 1}}, updated_at: 3}, me), false);

  expect("play_time create", await patch("stats/play_time", {days: {d20261201: {}}, updated_at: 1}, me), true);
  expect("play_time add a day", await patch("stats/play_time",
      {days: {d20261201: {}, d20261202: {}}, updated_at: 2}, me), true);

  // 本番の文書に古い項目が残っていても、決まった項目の更新は通る。
  expect("seed legacy field", await patch("stats/play_time", {legacy: 1}, "owner"), true);
  expect("update beside legacy field", await patch("stats/play_time",
      {days: {d20261201: {}, d20261202: {}, d20261203: {}}, updated_at: 3}, me), true);

  // 今週の主の順位表(27章)。score は手番と残りHPを詰めた2通りのどちらか。前より下げられない。
  const wb = "weekly_boss/2026-12-07/entries";
  const boss = (turns, hp, score) => ({turns, hp, score, name: "テスト", icon: "sand", updated_at: 1});
  const byTurns = (turns, hp) => boss(turns, hp, (999 - turns) * 1000 + hp);
  const byHp = (turns, hp) => boss(turns, hp, hp * 1000 + 999 - turns);
  expect("weekly_boss create own", await patch(`${wb}/uid-me`, byTurns(9, 10), me), true);
  expect("weekly_boss better", await patch(`${wb}/uid-me`, byTurns(8, 3), me), true);
  expect("weekly_boss worse", await patch(`${wb}/uid-me`, byTurns(12, 20), me), false);
  expect("weekly_boss by hp", await patch(`${wb}/uid-hp`, byHp(9, 20), token("uid-hp")), true);
  expect("weekly_boss false score", await patch(`${wb}/uid-new`, boss(9, 10, 999999), token("uid-new")), false);
  expect("weekly_boss no hp left", await patch(`${wb}/uid-new`, byTurns(9, 0), token("uid-new")), false);
  expect("weekly_boss other uid", await patch(`${wb}/uid-other`, byTurns(5, 5), me), false);
  expect("weekly_boss extra field", await patch(`${wb}/uid-me`, {...byTurns(5, 5), wins: 3}, me), false);
  expect("weekly_boss bad week", await patch("weekly_boss/x/entries/uid-me", byTurns(5, 5), me), false);
  expect("weekly_boss signed out", await patch(`${wb}/uid-me`, byTurns(5, 5), "none"), false);
  expect("weekly_boss delete", await del(`${wb}/uid-me`, me), false);

  // 今週のランク勝利数の順位表(28章)。本人のuidのドキュメントにだけ、0〜999の勝利数を書ける。
  const wk = "weekly_ranked/2026-12-07/entries";
  const entry = (wins) => ({wins, name: "テスト", icon: "sand", updated_at: 1});
  expect("weekly_ranked create own", await patch(`${wk}/uid-me`, entry(1), me), true);
  expect("weekly_ranked +1 win", await patch(`${wk}/uid-me`, entry(2), me), true);
  expect("weekly_ranked jump by 5", await patch(`${wk}/uid-me`, entry(7), me), false);
  expect("weekly_ranked go back", await patch(`${wk}/uid-me`, entry(1), me), false);
  expect("weekly_ranked create above 1", await patch(`${wk}/uid-new`, entry(5), token("uid-new")), false);
  expect("weekly_ranked over the cap", await patch(`${wk}/uid-me`, entry(1000), me), false);
  expect("weekly_ranked negative", await patch(`${wk}/uid-me`, entry(-1), me), false);
  expect("weekly_ranked other uid", await patch(`${wk}/uid-other`, entry(1), me), false);
  expect("weekly_ranked extra field", await patch(`${wk}/uid-me`, {...entry(1), hp: 3}, me), false);
  expect("weekly_ranked bad week", await patch("weekly_ranked/x/entries/uid-me", entry(1), me), false);
  expect("weekly_ranked signed out", await patch(`${wk}/uid-me`, entry(1), "none"), false);
  expect("weekly_ranked delete", await del(`${wk}/uid-me`, me), false);

  console.log(failed ? `${failed} failed` : "all passed");
  process.exit(failed ? 1 : 0);
})();
