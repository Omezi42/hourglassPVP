// 影あて: 毎日1つ、影だけで砂時計の名前を当てる(GameDesign.md 32章「影あて」)。
import {drawScene, markUrl} from "./engine.js";
import {BY_ID, CARDS, DAYS, css, dayKey, dayLabel, eraOf, formOf, paletteOf} from "./data.js";
import {ease, esc, fold, html, narrow, onLeave, run} from "./dom.js";
import {layout, poseOf, spread, standTop} from "./stage.js";
import {makeToy} from "./toy.js";

const TRIES = 6, PICKS = 6, STORE = "wiki_kage";

/** その日に答えたカードのid。日が替わったら空から。 */
function kept() {
  try {
    const saved = JSON.parse(localStorage.getItem(STORE));
    if (saved?.day === dayKey()) return saved.tries.filter((id) => BY_ID[id]).slice(0, TRIES);
  } catch { /* 控えが壊れていれば初めから */ }
  return [];
}
function keep(tries) {
  try { localStorage.setItem(STORE, JSON.stringify({day: dayKey(), tries: tries.map((card) => card.id)})); } catch { /* 残せなくても遊べる */ }
}

/** トップの入口に添える1行。 */
export function kageStatus() {
  const tries = kept();
  if (tries.includes(DAYS[dayKey()]?.kage)) return `${tries.length}回目で的中。次は0:00`;
  return tries.length >= TRIES ? "今日は当てられず。次は0:00" : "影だけで名前を当てる。6回まで";
}

const hint = (label, mine, theirs, more, less) => `<em class="${mine === theirs ? "hit" : ""}">${label}${mine} ${mine === theirs ? "同じ" : theirs > mine ? more : less}</em>`;

export function kagePage(root, today) {
  const day = dayKey(), answer = BY_ID[DAYS[day].kage], tries = kept().map((id) => BY_ID[id]);
  // 答えの色が漏れないよう、画面は今日のカードの色のまま
  const p = paletteOf(today), pool = CARDS.filter((card) => !card.is_spell);
  const stage = html(`<section class="stage open"><canvas class="scene" aria-hidden="true"></canvas><img class="shade" alt="今日の影"><div class="stand" hidden></div>
    <div class="about quiz"><h1>${fold("この影は、どの砂時計か")}</h1>
      <p class="flavor">${fold("外すたびに後ろの日へ砂が積もり、6回で満ちる。")}</p>
      <form autocomplete="off"><input id="guess" type="text" placeholder="砂時計の名前" aria-label="砂時計の名前" enterkeyhint="done"><button class="key">答える</button><div class="picks" hidden></div></form>
      <ol class="tries" aria-live="polite"></ol><div class="end"></div></div></section>`);
  root.append(stage);
  const shade = stage.querySelector(".shade"), stand = stage.querySelector(".stand"), about = stage.querySelector(".about"), form = stage.querySelector("form");
  const input = form.querySelector("input"), picks = form.querySelector(".picks"), list = stage.querySelector(".tries"), end = stage.querySelector(".end");
  const won = () => tries.includes(answer), over = () => won() || tries.length >= TRIES;
  const missed = () => tries.filter((card) => card !== answer).length;
  let pose, redraw = () => {}, toy = null;
  onLeave(() => toy?.stop());

  tries.forEach(addRow);
  if (over()) finish();
  layout(stage, () => (narrow() ? 700 : 760), (width, height, scene) => {
    pose = poseOf(width, height);
    if (!narrow()) { pose.r *= 1.12; pose.disc[1] += 24; pose.ground = pose.disc[1] + pose.r * 0.98; }
    pose.fronts = [{top: pose.ground - 8, bottom: height * 1.05, seed: 6, drift: narrow() ? [] : [[width * 1.02, 54, width * 0.24]]}];
    const tall = pose.r * 1.94;
    formOf(answer).then((made) => { shade.src = markUrl(made, css(p.plateLow)); });
    shade.style.cssText = `width:${tall}px;left:${pose.disc[0] - tall / 2}px;top:${standTop(pose.ground + 6, tall)}px`;
    stand.style.cssText = `left:${pose.disc[0] - spread(tall) / 2}px;top:${standTop(pose.ground + 6, tall)}px`;
    about.style.left = `${Math.max(width * 0.44, pose.disc[0] + pose.r + 80)}px`;
    about.style.top = `${narrow() ? pose.ground + 40 : 124}px`;
    redraw = (fill) => { grow(); drawScene(scene, width, stage.clientHeight, p, {...pose, fill}); };
    redraw(won() ? -1 : missed() / TRIES);
    if (over()) reveal();
  });

  /** 答えた行が増えるぶん、砂を下へ伸ばす。 */
  function grow() {
    const need = Math.max(about.offsetTop + about.offsetHeight + 76, narrow() ? 700 : 760);
    stage.style.height = `${need}px`;
    pose.fronts[0].bottom = need * 1.05;
  }
  /** 影を、色のついた器に替える。 */
  async function reveal() {
    toy?.stop();
    stand.replaceChildren();
    stand.hidden = false;
    toy = await makeToy(answer, stand, pose.r * 1.94, () => {});
    shade.hidden = true;
  }
  function addRow(card) {
    const mine = eraOf(card), same = mine === eraOf(answer);
    const hints = hint("コスト", card.cost, answer.cost, "もっと重い", "もっと軽い") + hint("砂の数", card.total_sand, answer.total_sand, "もっと多い", "もっと少ない") +
      `<em class="${same ? "hit" : ""}">${esc(mine.name)} ${same ? "同じ" : "ちがう"}</em>`;
    list.append(html(`<li><b>${esc(card.display_name)}</b>${card === answer ? '<em class="hit">的中</em>' : hints}</li>`));
  }
  function finish() {
    form.hidden = true;
    const result = won() ? `${tries.length}回目で的中` : "当てられず", grains = "●".repeat(missed()) + (won() ? "○" : "");
    const text = `砂時計アリーナ 影あて ${dayLabel(day)}\n${result} ${grains}\n${location.origin}/kage`;
    end.append(html(`<p class="won">${won() ? `${tries.length}回目で的中。` : "日が砂で満ちた。"}影は<a href="/c/${answer.id}">${esc(answer.display_name)}</a>。<br>次の影は0:00に出る。</p>`));
    const copy = html('<button class="key">結果をコピー</button>');
    copy.addEventListener("click", async () => {
      try { await navigator.clipboard.writeText(text); copy.textContent = "コピーしました"; } catch { copy.textContent = "コピーできませんでした"; }
    });
    end.append(copy);
  }
  async function guess(card) {
    if (tries.includes(card) || over()) return;
    tries.push(card);
    keep(tries);
    input.value = ""; picks.hidden = true;
    addRow(card);
    if (over()) finish();
    if (won()) { redraw(-1); reveal(); return; }
    const to = missed();
    await run(500, (t) => redraw((to - 1 + ease(t)) / TRIES));
    if (over()) reveal();
  }

  const found = () => {
    const word = input.value.trim();
    const at = (card) => card.display_name.indexOf(word);
    return word ? pool.filter((card) => at(card) >= 0 && !tries.includes(card)).sort((a, b) => at(a) - at(b)) : [];
  };
  input.addEventListener("input", () => {
    const cards = found().slice(0, PICKS);
    picks.hidden = !cards.length;
    picks.replaceChildren(...cards.map((card) => {
      const button = html(`<button type="button">${esc(card.display_name)}</button>`);
      button.addEventListener("click", () => guess(card));
      return button;
    }));
  });
  form.addEventListener("submit", (event) => {
    event.preventDefault();
    const cards = found(), exact = cards.find((card) => card.display_name === input.value.trim());
    if (exact || cards.length === 1) guess(exact ?? cards[0]);
  });
}
