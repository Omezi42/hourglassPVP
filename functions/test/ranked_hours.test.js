/**
 * 待機画面に出す「人が多い時間帯」(GameDesign.md 11章)の選び方を確かめる。
 *
 *     node --test functions/test/
 */

const test = require("node:test");
const assert = require("node:assert/strict");
const {rankedHours} = require("../wiki_stats");

const NOW = 1764900000;
const HOUR = 3600;
const JST = 9 * HOUR;

// 日本時間の hour 時ちょうどに始まった、NOW より前の時刻。
function atJstHour(hour, daysAgo = 1) {
  const dayStart = Math.floor((NOW + JST) / (24 * HOUR)) * 24 * HOUR - JST;
  return dayStart - daysAgo * 24 * HOUR + hour * HOUR;
}

function games(hour, count, kind = "random") {
  return Array.from({length: count}, () => ({kind, started_at: atJstHour(hour)}));
}

test("the busiest two hours wins, counting ranked records stored as random", () => {
  const records = [...games(21, 4), ...games(22, 4), ...games(12, 5)];
  assert.deepEqual(rankedHours(records, NOW), {start_hour: 21, games: 13});
});

test("the window wraps from 23 to 0", () => {
  const records = [...games(23, 5), ...games(0, 5), ...games(12, 3)];
  assert.equal(rankedHours(records, NOW).start_hour, 23);
});

test("too few games shows nothing", () => {
  assert.deepEqual(rankedHours(games(21, 9), NOW), {start_hour: -1, games: 9});
});

test("room matches and records older than 30 days are ignored", () => {
  const old = Array.from({length: 10}, () => ({kind: "ranked", started_at: atJstHour(8, 40)}));
  const records = [...games(21, 10, "room"), ...old];
  assert.equal(rankedHours(records, NOW).start_hour, -1);
});
