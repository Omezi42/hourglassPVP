/**
 * 攻略サイトの「みんなの統計」に出す集計を作る(GameDesign.md 32章 / Architecture.md 10.21節)。
 * match_records を全件読み直し、誰でも読める public_stats/ へ書き出す。
 */

const RECORD_FIELDS = [
  "build", "version", "kind", "winner", "end_reason", "turns", "deck_a", "deck_b", "started_at",
];
const END_REASONS = ["hp", "surrender", "timeout", "draw"];
const KINDS = ["ranked", "room"];
// 記録はランクマッチ(と統合前のランダムマッチ)を "random" で持つ(Architecture.md 10.9節)。
const KIND_ALIASES = {random: "ranked"};
const BATCH_LIMIT = 400;
// 待機画面に出す「人が多い時間帯」(GameDesign.md 11章)。
const RANKED_HOURS_DAYS = 30;
const RANKED_HOURS_SPAN = 2;
const RANKED_HOURS_MIN_GAMES = 10;
const JST_OFFSET_SECONDS = 9 * 3600;
const SECONDS_PER_HOUR = 3600;
const HOURS_PER_DAY = 24;

function emptyKind() {
  const end = {};
  for (const reason of END_REASONS) end[reason] = 0;
  return {games: 0, decided: 0, first_wins: 0, turns: 0, end, cards: {}};
}

function emptyBucket() {
  const kinds = {};
  for (const kind of KINDS) kinds[kind] = emptyKind();
  return {kinds};
}

// MatchRecordService._count_deck() と同じく、同じカードの重複は1回として数える。
function countDeck(cards, ids, won) {
  for (const id of new Set((ids || []).map(String))) {
    if (!id) continue;
    const entry = cards[id] || (cards[id] = {g: 0, w: 0});
    entry.g += 1;
    if (won) entry.w += 1;
  }
}

function addRecord(bucket, record) {
  const kindKey = KIND_ALIASES[record.kind] || record.kind;
  const stats = bucket.kinds[kindKey];
  if (!stats) return;
  const reason = END_REASONS.includes(record.end_reason) ? record.end_reason : "hp";
  // 記録の winner は引き分けでも "b" になるため、end_reason で見分ける。
  const decided = reason !== "draw";
  stats.games += 1;
  stats.turns += Number(record.turns) || 0;
  stats.end[reason] += 1;
  if (decided) {
    stats.decided += 1;
    if (record.winner === "a") stats.first_wins += 1;
  }
  countDeck(stats.cards, record.deck_a, decided && record.winner === "a");
  countDeck(stats.cards, record.deck_b, decided && record.winner === "b");
}

function aggregate(records) {
  const all = emptyBucket();
  const builds = new Map();
  for (const record of records) {
    if (!record.build) continue;
    addRecord(all, record);
    if (!builds.has(record.build)) {
      builds.set(record.build, {version: record.version || "", games: 0, bucket: emptyBucket()});
    }
    const entry = builds.get(record.build);
    entry.games += 1;
    addRecord(entry.bucket, record);
  }
  return {all, builds};
}

// 直近30日のランクマッチが最も多い連続2時間の始まり(日本時間の時)。局数が足りなければ -1。
function rankedHours(records, nowSeconds) {
  const since = nowSeconds - RANKED_HOURS_DAYS * HOURS_PER_DAY * SECONDS_PER_HOUR;
  const hours = new Array(HOURS_PER_DAY).fill(0);
  let games = 0;
  for (const record of records) {
    const kind = KIND_ALIASES[record.kind] || record.kind;
    const started = Number(record.started_at) || 0;
    if (kind !== "ranked" || started < since || started > nowSeconds) continue;
    const hour = Math.floor((started + JST_OFFSET_SECONDS) / SECONDS_PER_HOUR) % HOURS_PER_DAY;
    hours[hour] += 1;
    games += 1;
  }
  if (games < RANKED_HOURS_MIN_GAMES) return {start_hour: -1, games};
  let best = 0;
  let bestCount = -1;
  for (let start = 0; start < HOURS_PER_DAY; start += 1) {
    let count = 0;
    for (let i = 0; i < RANKED_HOURS_SPAN; i += 1) count += hours[(start + i) % HOURS_PER_DAY];
    if (count > bestCount) {
      best = start;
      bestCount = count;
    }
  }
  return {start_hour: best, games};
}

async function publishWikiStats(db) {
  const snapshot = await db.collection("match_records").select(...RECORD_FIELDS).get();
  const records = snapshot.docs.map((doc) => doc.data());
  const {all, builds} = aggregate(records);
  const updatedAt = Date.now() / 1000;
  const index = {
    updated_at: updatedAt,
    games: snapshot.size,
    builds: [...builds.entries()]
        .map(([build, entry]) => ({build, version: entry.version, games: entry.games}))
        .sort((a, b) => b.build.localeCompare(a.build)),
  };

  const writes = [
    ["wiki_all", {...all, updated_at: updatedAt}],
    ["ranked_hours", {...rankedHours(records, updatedAt), updated_at: updatedAt}],
  ];
  for (const [build, entry] of builds) {
    writes.push([`wiki_b${build}`, {...entry.bucket, updated_at: updatedAt}]);
  }
  for (let i = 0; i < writes.length; i += BATCH_LIMIT) {
    const batch = db.batch();
    for (const [id, data] of writes.slice(i, i + BATCH_LIMIT)) {
      batch.set(db.collection("public_stats").doc(id), data);
    }
    await batch.commit();
  }
  // 版ごとの文書を書き終えてから一覧を差し替え、サイトが存在しない版を引かないようにする。
  await db.collection("public_stats").doc("wiki_index").set(index);
  return index;
}

module.exports = {publishWikiStats, aggregate, rankedHours};
