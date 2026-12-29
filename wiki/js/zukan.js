// 図鑑: 新しい刻ほど上に積もった地層(GameDesign.md 32章「図鑑」)。
import {drawLayer, drawOnce, drawStamp, loadImage, markUrl} from "./engine.js";
import {BY_ID, CARDS, ERAS, cardsIn, css, cssVars, eraOf, formOf, healthOf, paletteOf, wordsOf} from "./data.js";
import {esc, fold, html, named, narrow, onLeave, still} from "./dom.js";
import {keepUrl} from "./nav.js";
import {effectHtml} from "./stage.js";
import {placed} from "./toy.js";

const TOP_COST = 8, TILE_HEIGHT = 140, STAMP_SIZE = 96, LIP = 44, CALM_FRAMES = 10;
// 棚の高さの見積もり: 1枚ぶんの幅・1段の高さ・棚の左右に空く幅。SHELF_PAD は棚の余白(css/site.css の .shelf と同じ値)
const SHELF = {wide: [162, 300, 300], small: [110, 284, 40]}, SHELF_PAD = 8, SHELVES_KEY = "wiki_shelves";
const KINDS = [["all", "すべて"], ["glass", "砂時計"], ["spell", "砂術"]];
const paleOf = (era) => paletteOf(BY_ID[era.art]);

export function tile(card) {
  const nums = card.is_spell ? "" : `<span class="mini atk">${card.initial_attack}</span><span class="mini hp">${healthOf(card)}</span>`;
  const gem = eraOf(card).wave ? `<i class="gem r${card.rarity}"></i>` : "";
  return `<li data-id="${card.id}"><a href="/c/${card.id}"><span class="art"><canvas width="1" height="1"${card.is_spell ? ' class="stamp"' : ""}></canvas><span class="mini cost">${card.cost}</span>${nums}</span>${named(card.display_name, gem)}<p>${effectHtml(card)}</p></a></li>`;
}

/** 1つずつ描いて、あいだに操作を受ける。形は先にまとめて頼んでおく。 */
let queue = Promise.resolve();
export function fillTiles(items, pale = null) {
  for (const li of items) {
    const card = BY_ID[li.dataset.id];
    formOf(card).catch(() => {});
    queue = queue.then(() => (li.isConnected ? fillTile(li, card, pale) : null)).catch(() => {}).then(() => new Promise((done) => setTimeout(done)));
  }
}
async function fillTile(li, card, pale) {
  const canvas = li.querySelector("canvas");
  if (card.is_spell) drawStamp(canvas, await loadImage(markUrl(await formOf(card), "#fff")), STAMP_SIZE, pale ?? paleOf(eraOf(card)));
  else await drawOnce(card, canvas, TILE_HEIGHT, placed(card));
}

/** 絞り込みはURLに残す(?q=守護&cost=1,2&kind=spell)。 */
function readPick() {
  const query = new URLSearchParams(location.search), kind = query.get("kind");
  return {
    word: query.get("q") ?? "",
    costs: new Set((query.get("cost") ?? "").split(",").filter((n) => /^[0-8]$/.test(n)).map(Number)),
    kind: KINDS.some(([key]) => key === kind) ? kind : "all",
  };
}
function writePick({word, costs, kind}) {
  const query = new URLSearchParams();
  if (word) query.set("q", word);
  if (costs.size) query.set("cost", [...costs].sort().join(","));
  if (kind !== "all") query.set("kind", kind);
  const text = query.toString().replaceAll("%2C", ",");
  keepUrl(text ? `/?${text}#zukan` : `/${location.hash}`);
}
const fits = (card, {word, costs, kind}) => (!word || `${card.display_name} ${wordsOf(card)}`.toLowerCase().includes(word.toLowerCase())) &&
  (!costs.size || costs.has(Math.min(card.cost, TOP_COST))) && (kind === "all" || (kind === "spell") === card.is_spell);

/**
 * 棚の高さ。遠い棚は配置を計算しない(css/site.css の content-visibility)ので、代わりの高さを渡す。
 * 前に見たときの高さが残っていればそれを使う(戻ったときの位置がずれないように)。
 */
function shelfHeights() {
  try {
    const kept = JSON.parse(sessionStorage.getItem(SHELVES_KEY));
    if (kept?.width === innerWidth && kept.heights.length === ERAS.length) return kept.heights;
  } catch { /* 控えが壊れていれば見積もる */ }
  const [tileWidth, rowHeight, around] = narrow() ? SHELF.small : SHELF.wide, columns = Math.max(Math.floor((document.documentElement.clientWidth - around) / tileWidth), 1);
  return ERAS.map((era) => Math.ceil(cardsIn(era).length / columns) * rowHeight);
}
function keepShelves(shelves) {
  const heights = shelves.map((shelf) => shelf.offsetHeight - SHELF_PAD * 2);
  try { sessionStorage.setItem(SHELVES_KEY, JSON.stringify({width: innerWidth, heights})); } catch { /* 控えられなくても出せる */ }
}

export function zukan(ready) {
  const pick = readPick(), talls = shelfHeights();
  const box = html(`<section class="zukan" id="zukan">
    <div class="finder">
      <input id="find" type="search" placeholder="名前や効果で探す" aria-label="カードを探す" value="${esc(pick.word)}">
      <div class="costs" role="group" aria-label="コスト">${Array.from({length: TOP_COST + 1}, (_, n) => `<button data-cost="${n}" aria-pressed="${pick.costs.has(n)}" aria-label="コスト${n}${n === TOP_COST ? "以上" : ""}"><i>${n}${n === TOP_COST ? "+" : ""}</i></button>`).join("")}</div>
      <div class="kinds" role="group" aria-label="種類">${KINDS.map(([key, label]) => `<button data-kind="${key}" aria-pressed="${pick.kind === key}">${label}</button>`).join("")}</div>
      <span class="count" aria-live="polite"></span></div>
    ${ERAS.map((era, i) => `<section class="era" id="era-${i}" data-at="${i}" style="${cssVars(paleOf(era))}"><canvas aria-hidden="true"></canvas>
      <header><h3>${esc(era.name)}</h3><p>${[era.wave, era.about].filter(Boolean).map(fold).join("　")}</p></header>
      <ul class="shelf" style="--tall:${talls[i]}px">${cardsIn(era).map(tile).join("")}</ul></section>`).join("")}
    <p class="none" hidden>${fold("この条件のカードはありません。語を短くするか、コストの印を外すと見つかります")}</p>
    <nav class="core" aria-label="刻へ移る">${ERAS.map((era, i) => `<a href="#era-${i}" data-to="era-${i}" style="--n:${cardsIn(era).length};--sandMid:${css(paleOf(era).sandMid)}"><span>${esc(era.name)}</span></a>`).join("")}</nav>
  </section>`);
  const layers = [...box.querySelectorAll(".era")], core = box.querySelector(".core"), count = box.querySelector(".count");

  // 画面に近い地層だけを描く
  const sizes = new WeakMap(), filled = new WeakSet(), near = new Set();
  const paintGround = (layer) => {
    const width = layer.clientWidth, height = layer.clientHeight, key = `${width}x${height}`;
    if (!height || sizes.get(layer) === key) return;
    sizes.set(layer, key);
    drawLayer(layer.querySelector("canvas"), width, height, paleOf(ERAS[layer.dataset.at]), +layer.dataset.at + 1, LIP);
  };
  const watch = new IntersectionObserver((entries) => {
    for (const {target, isIntersecting} of entries) {
      isIntersecting ? near.add(target) : near.delete(target);
      if (!isIntersecting) continue;
      paintGround(target);
      if (!filled.has(target)) { filled.add(target); fillTiles(target.querySelectorAll("li")); }
    }
  }, {rootMargin: "900px 0px"});
  const resized = new ResizeObserver((entries) => { for (const {target} of entries) if (near.has(target)) paintGround(target); });
  ready.then(() => layers.forEach((layer) => { watch.observe(layer); resized.observe(layer); }));

  // 右端の柱: いまいる刻を示し、押すとその刻へ移る
  let resting = 0;
  const follow = () => {
    core.classList.add("moving"); clearTimeout(resting); resting = setTimeout(() => core.classList.remove("moving"), 900);
    const {top, bottom} = box.getBoundingClientRect();
    core.classList.toggle("on", top < 200 && bottom > innerHeight * 0.8);
    const at = layers.findLast((layer) => !layer.hidden && layer.getBoundingClientRect().top < innerHeight * 0.4);
    for (const link of core.children) link.dataset.to === at?.id ? link.setAttribute("aria-current", "true") : link.removeAttribute("aria-current");
  };
  addEventListener("scroll", follow, {passive: true});
  const keep = () => { if (!box.classList.contains("sifted")) keepShelves(layers.map((layer) => layer.querySelector(".shelf"))); };
  addEventListener("pagehide", keep);
  // 刻へ送る。途中の棚は近づいてから高さが決まるので、止まったところで合わせ直す(人が送り始めたらやめる)
  let landing = 0;
  const land = (layer) => {
    const own = ++landing;
    let last = scrollY, calm = 0;
    const look = () => {
      if (own !== landing) return;
      calm = scrollY === last ? calm + 1 : 0;
      last = scrollY;
      calm < CALM_FRAMES ? requestAnimationFrame(look) : layer.scrollIntoView();
    };
    layer.scrollIntoView({behavior: still ? "auto" : "smooth"});
    requestAnimationFrame(look);
  };
  for (const type of ["wheel", "touchstart", "keydown"]) box.addEventListener(type, () => { landing++; }, {passive: true});
  onLeave(() => { keep(); landing++; watch.disconnect(); resized.disconnect(); removeEventListener("scroll", follow); removeEventListener("pagehide", keep); });
  core.addEventListener("click", (event) => {
    const link = event.target.closest("a");
    if (!link) return;
    event.preventDefault();
    land(box.querySelector(`#${link.dataset.to}`));
  });

  const sift = () => {
    let shown = 0;
    for (const layer of layers) {
      let here = 0;
      for (const li of layer.querySelectorAll("li")) { li.hidden = !fits(BY_ID[li.dataset.id], pick); here += !li.hidden; }
      layer.hidden = !here;
      layer.classList.toggle("first", here > 0 && !shown);
      shown += here;
    }
    box.querySelector(".none").hidden = shown > 0;
    core.hidden = !shown;
    box.classList.toggle("sifted", shown < CARDS.length);
    count.textContent = shown === CARDS.length ? `${CARDS.length}枚` : `${CARDS.length}枚のうち${shown}枚`;
    if (box.isConnected) follow();
  };
  const changed = () => { writePick(pick); sift(); };
  box.querySelector("#find").addEventListener("input", (event) => { pick.word = event.target.value.trim(); changed(); });
  box.querySelector(".costs").addEventListener("click", (event) => {
    const button = event.target.closest("button");
    if (!button) return;
    const cost = +button.dataset.cost, on = !pick.costs.has(cost);
    on ? pick.costs.add(cost) : pick.costs.delete(cost);
    button.setAttribute("aria-pressed", on);
    changed();
  });
  box.querySelector(".kinds").addEventListener("click", (event) => {
    const button = event.target.closest("button");
    if (!button) return;
    pick.kind = button.dataset.kind;
    for (const other of button.parentElement.children) other.setAttribute("aria-pressed", other === button);
    changed();
  });
  sift();
  return box;
}
