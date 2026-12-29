// ゲームから書き出したデータを読む(Architecture.md 10.21節「書き出すデータ」)。
import {readPublicStats} from "./firestore.js";

const DEFAULT_CARD = "sand";
const JST_HOURS = 9, SPOTLIGHT_HOUR = 12, HOUR_MS = 3600 * 1000;
const SPOTLIGHT_KEY = "wiki_today", SPOTLIGHT_WAIT_MS = 1500;

export const CARDS = [], BY_ID = {}, ERAS = [], DAYS = {};
/** 全カード共通の色(engine.js が使う)。 */
export const tones = {sky: [0, 0, 0], deep: [0, 0, 0]};
const palettes = {}, forms = new Map();

export const css = (c) => `rgb(${c.map((v) => Math.round(v * 255)).join(" ")})`;
const rgb = (hex) => [1, 3, 5].map((at) => parseInt(hex.slice(at, at + 2), 16) / 255);
const camel = (key) => key.replace(/_(\w)/g, (_, letter) => letter.toUpperCase());
export const cssVars = (p) => Object.entries(p).map(([key, value]) => `--${key}:${css(value)}`).join(";");

async function json(path) {
  const response = await fetch(path);
  if (!response.ok) throw new Error(`${path}: ${response.status}`);
  return response.json();
}

let loading = null;
/** 最初に1度だけ読むもの。何度呼んでもよい。 */
export function loadData() {
  return (loading ??= Promise.all(["cards", "eras", "palettes", "days"].map((name) => json(`/data/${name}.json`))).then(([cards, eras, colors, days]) => {
    CARDS.push(...cards.cards);
    for (const card of CARDS) {
      BY_ID[card.id] = card;
      palettes[card.id] = Object.fromEntries(Object.entries(colors.cards[card.id]).map(([key, hex]) => [camel(key), rgb(hex)]));
    }
    ERAS.push(...eras);
    Object.assign(DAYS, days);
    tones.sky = rgb(colors.sky); tones.deep = rgb(colors.deep);
  }));
}

export const paletteOf = (card) => palettes[card.id];
export const eraOf = (card) => ERAS.find((era) => era.id === card.era);
export const compareByCost = (a, b) => a.cost - b.cost || a.pool_index - b.pool_index;
export const cardsIn = (era) => CARDS.filter((card) => card.era === era.id).sort(compareByCost);
export const healthOf = (card) => card.total_sand - card.initial_attack;
/** 札の全文を、探すための1行にする。 */
export const wordsOf = (card) => card.text.flat().join(" ").replaceAll("|", "");

/** 器(砂術は紋章だけ)の形。見えた器のぶんだけ読む。 */
export function formOf(card) {
  if (!forms.has(card.id)) forms.set(card.id, json(`/data/forms/${card.id}.json`));
  return forms.get(card.id);
}

/** 日本時間の日付(ゲームの DailyPuzzle.date_key() と同じ区切り)。 */
export const dayKey = (hours = 0) => new Date(Date.now() + (JST_HOURS + hours) * HOUR_MS).toISOString().slice(0, 10);

export const dayLabel = (key) => { const [, month, day] = key.split("-").map(Number); return `${month}月${day}日`; };

/** 今日のカードのid。{id, day: そのカードの日, kept: 控えから読んだか}。読めなければ null。 */
async function findSpotlight() {
  const day = dayKey(-SPOTLIGHT_HOUR);
  try {
    const kept = JSON.parse(localStorage.getItem(SPOTLIGHT_KEY));
    if (kept?.day === day) return {...kept, kept: true};
  } catch { /* 控えが壊れていれば読み直す */ }
  const wait = new Promise((done) => setTimeout(done, SPOTLIGHT_WAIT_MS));
  const found = await Promise.race([readPublicStats("card_spotlight").catch(() => null), wait]);
  return found && {id: found.card_id, day: found.date, kept: false};
}
let spotlight = null, askedDay = "";
/** 今日のカードを調べる。カードの一覧を待たずに始められるよう、器の形もここで頼む。 */
export function askToday() {
  const day = dayKey(-SPOTLIGHT_HOUR);
  if (!spotlight || askedDay !== day) {
    askedDay = day;
    spotlight = findSpotlight();
    spotlight.then((found) => {
      if (!found) spotlight = null; // 次に開いたとき調べ直す
      return formOf({id: found?.id ?? DEFAULT_CARD});
    }).catch(() => {});
  }
  return spotlight;
}
/** 今日のカード。正午に替わる。読めない・砂術・知らないidのときはサンド。 */
export async function todayCard() {
  const [found] = await Promise.all([askToday(), loadData()]), card = BY_ID[found?.id];
  if (!card || card.is_spell) return BY_ID[DEFAULT_CARD];
  // 正午を過ぎても投稿がまだのときは、前の日の1枚を出すだけにして控えない
  if (!found.kept && found.day === dayKey(-SPOTLIGHT_HOUR)) try { localStorage.setItem(SPOTLIGHT_KEY, JSON.stringify({day: found.day, id: card.id})); } catch { /* 控えられなくても出せる */ }
  return card;
}
