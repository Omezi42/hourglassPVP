// ページの切り替え(Architecture.md 10.21節「ページの入口」)。
import {currentUser, signOut} from "./auth.js";
import {cardPage} from "./card.js";
import {BY_ID, DAYS, askToday, cssVars, dayKey, loadData, paletteOf, todayCard} from "./data.js";
import {DECK_PATH, deckColor, deckPage} from "./deck.js";
import {NARROW, fold, html, leave} from "./dom.js";
import {releaseTextures} from "./engine.js";
import {introducePage} from "./introduce.js";
import {kagePage} from "./kage.js";
import {loginPage} from "./login.js";
import {mypagePage} from "./mypage.js";
import {startNav} from "./nav.js";
import {rankingPage} from "./ranking.js";
import {REPLAY_HASH, REPLAY_PATH, replayPage, sharedReplayPage} from "./replay.js";
import {statsPage} from "./stats.js";
import {tomePage} from "./tome.js";
import {topPage} from "./top.js";

const SITE_NAME = "砂時計アリーナ図鑑";
const CARD_PATH = /^\/c\/(\w+)(?:\.html)?$/;
const OPEN_PAGES = {stats: ["みんなの統計", statsPage], ranking: ["ランキング", rankingPage], login: ["ログイン", loginPage]};
// ログインの要るページ
const OWN_PAGES = {mypage: ["マイページ", mypagePage], introduce: ["デッキを紹介する", introducePage]};
const root = document.getElementById("page");
let opened = "", turn = 0;

/** URLから、開くページを決める。{key: 同じページかの見分け, title, nav, color: 画面の色を決めるカード, show(今日のカード, 入れ物)} */
function pageAt() {
  const {pathname} = location, name = location.hash.slice(1);
  const open = (key, title, page, ...rest) => ({key, title, show: (today, box) => page(box, today, ...rest)});
  const own = (key, title, page, ...rest) => (currentUser() ? {key, title, show: async (today, box) => { await page(box, today, ...rest); if (!currentUser()) redraw(); }} : {key: `${key}?login`, title: "ログイン", show: (today, box) => loginPage(box, today, redraw)});
  if (!name) {
    const deck = DECK_PATH.exec(pathname), replay = REPLAY_PATH.exec(pathname);
    if (deck) return {...open(pathname, "デッキ", deckPage, deck[1]), color: () => deckColor(deck[1])};
    if (replay) return open(pathname, "リプレイ", sharedReplayPage, replay[1]);
  }
  if (name in OPEN_PAGES) return open(`#${name}`, ...OPEN_PAGES[name]);
  if (name in OWN_PAGES) return own(`#${name}`, ...OWN_PAGES[name]);
  const mine = REPLAY_HASH.exec(name);
  if (mine) return own(`#${name}`, "リプレイ", replayPage, mine[1]);

  const day = DAYS[dayKey()], card = BY_ID[CARD_PATH.exec(pathname)?.[1]];
  if (card) return {key: pathname, title: card.display_name, color: () => card, show: () => cardPage(root, card)};
  if (/^\/kage(\.html)?$/.test(pathname) && day?.kage) return {key: "/kage", nav: "/kage", title: "影あて", show: (today) => kagePage(root, today)};
  if (/^\/tome(\.html)?$/.test(pathname) && day?.tome) return {key: "/tome", nav: "/tome", title: "今日の1問", show: (today) => tomePage(root, today)};
  return {key: "/", title: null, show: (today) => topPage(root, today)};
}

function renderAccount() {
  const user = currentUser(), slot = document.getElementById("account");
  if (!user) { slot.replaceChildren(html('<a href="/#login">ログイン</a>')); return; }
  const out = html('<button type="button">ログアウト</button>');
  out.addEventListener("click", () => { signOut(); opened = ""; route(null); });
  slot.replaceChildren(html(`<a href="/#mypage">マイページ</a>`), out);
}

/** y は、戻ったときに送っておく位置(初めて開くときは null)。 */
async function route(y) {
  const mine = ++turn;
  await loadData();
  const page = pageAt(), color = await page.color?.() ?? await todayCard();
  if (mine !== turn) return;
  renderAccount();
  const spot = page.key === "/" ? location.hash.slice(1).replace(/^cards$/, "zukan") : ""; // #cards は前のサイトの入口
  if (page.key !== opened) {
    opened = page.key;
    leave();
    releaseTextures();
    root.replaceChildren();
    document.documentElement.style.cssText = cssVars(paletteOf(color));
    document.title = page.title ? `${page.title} | ${SITE_NAME}` : SITE_NAME;
    for (const link of document.querySelectorAll(".bar nav a")) link.pathname === page.nav ? link.setAttribute("aria-current", "page") : link.removeAttribute("aria-current");
    // 通信を待つページは、この入れ物の中だけに置く(待つあいだに別のページへ移ると、入れ物ごと外れている)
    const box = document.createElement("div");
    root.append(box);
    await page.show(color, box);
    if (mine !== turn) return;
  }
  document.body.classList.add("ready");
  if (y !== null) scrollTo(0, y);
  else if (spot) document.getElementById(spot)?.scrollIntoView();
  else scrollTo(0, 0);
}
function redraw() { opened = ""; route(scrollY); }

startNav(route);
if (!CARD_PATH.test(location.pathname)) askToday();
// 横長と縦長では組み方が違うので、境を越えたら組み直す
NARROW.addEventListener("change", redraw);
addEventListener("wiki-redraw", redraw);
loadData().then(() => {
  if (!DAYS[dayKey()]?.kage) document.querySelector('.bar a[href="/kage"]').remove();
  if (!DAYS[dayKey()]?.tome) document.querySelector('.bar a[href="/tome"]').remove();
});
route(history.state?.y ?? null).catch(() => {
  document.body.classList.add("ready");
  root.replaceChildren(html(`<p class="none">${fold("読み込めませんでした。少し待ってから開き直してください")}</p>`));
});
