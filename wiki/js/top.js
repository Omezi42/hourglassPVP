// トップ: 今日のカードの砂時計・毎日の2つ・図鑑(GameDesign.md 32章「トップ」)。
import {drawLayer, markUrl} from "./engine.js";
import {BY_ID, DAYS, css, dayKey, formOf, paletteOf} from "./data.js";
import {fold, html, narrow} from "./dom.js";
import {kageStatus} from "./kage.js";
import {loadTome} from "./tome.js";
import {cardStage} from "./stage.js";
import {zukan} from "./zukan.js";

export function topPage(root, today) {
  const p = paletteOf(today), day = DAYS[dayKey()];
  const slab = html(`<div class="slab">
    ${day?.kage ? `<a href="/kage"><img alt="" width="96" height="96"><div><strong>影あて</strong><span>${kageStatus()}</span></div></a>` : ""}
    ${day?.tome ? '<a href="/tome"><div><strong>今日の1問</strong><span id="tome-line"></span></div></a>' : ""}</div>`);
  if (day?.kage) formOf(BY_ID[day.kage]).then((form) => { slab.querySelector("img").src = markUrl(form, css(p.accent)); });
  if (day?.tome) loadTome().then((tome) => { slab.querySelector("#tome-line").textContent = `相手のHP${tome.foe_hp}を、この手番で0にする`; });
  const lead = html(`<div class="zukan-lead"><h2>図鑑</h2><p>${fold("新しい刻ほど上に、古い刻ほど深くに積もっている。")}</p></div>`);
  const stage = cardStage(root, today, slab);
  root.append(zukan(stage.ready));
  // 横長では板を砂丘の中へ、縦長では舞台のすぐ下へ
  if (narrow()) {
    stage.after(slab, lead);
    const ground = html('<canvas aria-hidden="true"></canvas>');
    lead.prepend(ground);
    drawLayer(ground, lead.clientWidth, lead.clientHeight, p, 2, 26);
  } else {
    stage.append(lead);
  }
}
