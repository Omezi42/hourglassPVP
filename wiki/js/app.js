// ページの切り替え(Architecture.md 10.21節「ページの入口」)。
import {currentUser, signOut} from "./auth.js";
import {cardPage} from "./card.js";
import {BY_ID, DAYS, cssVars, dayKey, loadData, paletteOf, todayCard} from "./data.js";
import {DECK_PATH, renderDeckPage} from "./deck.js";
import {NARROW, el, html, leave} from "./dom.js";
import {releaseTextures} from "./engine.js";
import {renderIntroducePage} from "./introduce.js";
import {kagePage} from "./kage.js";
import {renderLoginPage} from "./login.js";
import {renderMypagePage} from "./mypage.js";
import {startNav} from "./nav.js";
import {renderRankingPage} from "./ranking.js";
import {REPLAY_HASH, REPLAY_PATH, renderReplayPage, renderSharedReplayPage} from "./replay.js";
import {renderStatsPage} from "./stats.js";
import {tomePage} from "./tome.js";
import {topPage} from "./top.js";

const SITE_NAME = "砂時計アリーナ図鑑";
const CARD_PATH = /^\/c\/(\w+)(?:\.html)?$/;
const PLAIN_PAGES = {
  stats: ["みんなの統計", renderStatsPage],
  ranking: ["ランキング", renderRankingPage],
  introduce: ["デッキを紹介する", renderIntroducePage],
  mypage: ["マイページ", renderMypagePage],
  login: ["ログイン", renderLoginPage],
};
const root = document.getElementById("page");
let opened = "", turn = 0;

/** URLから、開くページを決める。{key: 同じページかの見分け, title, nav, show} */
function pageAt() {
  const {pathname} = location, name = location.hash.slice(1);
  const plain = (key, title, render) => ({key, title, show: () => plainPage(render)});
  if (!name) {
    const deck = DECK_PATH.exec(pathname), replay = REPLAY_PATH.exec(pathname);
    if (deck) return plain(pathname, null, (page) => renderDeckPage(page, deck[1]));
    if (replay) return plain(pathname, "リプレイ", (page) => renderSharedReplayPage(page, replay[1]));
  }
  if (name in PLAIN_PAGES) return plain(`#${name}`, ...PLAIN_PAGES[name]);
  const mine = REPLAY_HASH.exec(name);
  if (mine) return plain(`#${name}`, "リプレイ", (page) => renderReplayPage(page, mine[1]));

  const day = DAYS[dayKey()], card = BY_ID[CARD_PATH.exec(pathname)?.[1]];
  if (card) return {key: pathname, title: card.display_name, color: card, show: () => cardPage(root, card)};
  if (/^\/kage(\.html)?$/.test(pathname) && day?.kage) return {key: "/kage", nav: "/kage", title: "影あて", show: (today) => kagePage(root, today)};
  if (/^\/tome(\.html)?$/.test(pathname) && day?.tome) return {key: "/tome", nav: "/tome", title: "今日の1問", show: (today) => tomePage(root, today)};
  return {key: "/", title: null, show: (today) => topPage(root, today)};
}

/** 統計・マイページなど、文字と表のページ。 */
function plainPage(render) {
  const page = el("div", {class: "page"});
  root.append(el("div", {class: "plain"}, [page]));
  return render(page);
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
  const page = pageAt(), color = page.color ?? await todayCard();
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
    await page.show(color);
    if (mine !== turn) return;
  }
  document.body.classList.add("ready");
  if (y !== null) scrollTo(0, y);
  else if (spot) document.getElementById(spot)?.scrollIntoView();
  else scrollTo(0, 0);
}
const redraw = () => { opened = ""; route(scrollY); };

startNav(route);
// 横長と縦長では組み方が違うので、境を越えたら組み直す
NARROW.addEventListener("change", redraw);
addEventListener("wiki-redraw", redraw);
loadData().then(() => {
  if (!DAYS[dayKey()]?.kage) document.querySelector('.bar a[href="/kage"]').remove();
  if (!DAYS[dayKey()]?.tome) document.querySelector('.bar a[href="/tome"]').remove();
});
route(history.state?.y ?? null).catch(() => {
  document.body.classList.add("ready");
  root.replaceChildren(html('<p class="none">読み込めなかった。少し待ってから開き直す。</p>'));
});
