// 残りのページ(統計・マイページ・デッキ)が使う、カードの一覧と小さな札。
import {CARDS, loadData} from "./data.js";
import {el} from "./dom.js";
import {go} from "./nav.js";

export const loadCards = () => loadData().then(() => CARDS);
export const thumbUrl = (card) => `/art/${card.id}_thumb.webp`;
export const compareByCost = (a, b) => a.cost - b.cost || a.pool_index - b.pool_index;
export const openCard = (card) => go(`/c/${card.id}`);

export function tile(card, count = 1) {
  const nums = el("div", {class: "card-tile__nums"});
  nums.innerHTML = `<span>コスト <b>${card.cost}</b></span>` +
    (card.is_spell ? "" : `<span>総量 <b>${card.total_sand}</b></span>`);
  const name = el("p", {class: "card-tile__name", text: card.display_name});
  if (count > 1) name.append(el("span", {class: "badge badge--count", text: `×${count}`}));
  if (card.is_spell) name.append(el("span", {class: "badge", text: "砂術"}));
  return el("a", {class: "card-tile", href: `/c/${card.id}`}, [
    el("img", {src: thumbUrl(card), alt: "", loading: "lazy", width: "64", height: "84"}),
    el("div", {}, [name, nums, el("p", {class: "card-tile__text", text: card.describe})]),
  ]);
}
