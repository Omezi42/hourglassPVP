// 画面を組む小さな道具。
/** 文字列のHTMLから要素を1つ作る。データを差し込むときは esc() を通す。 */
export function html(markup) {
  const template = document.createElement("template");
  template.innerHTML = markup.trim();
  return template.content.firstElementChild;
}
export const esc = (text) => String(text).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
const JOIN = "\u2060";
/** 文を、語の区切り(助詞・句読点の後ろ)でだけ折れるようにする。css/site.css の word-break: keep-all と組で働く。「攻撃力+1」「#紹介」は離さない。 */
export const fold = (text) => esc(String(text).replace(/#|(?=[+-]\d)/g, `$&${JOIN}`))
  .replace(/(から|まで|より|[はがをにでとのもへなてたる、。・」])(?=[一-龠ァ-ヶA-Za-z0-9「#])|(?=など)/g, "$1<wbr>");
/** 枠に収まる大きさで1行に出す名前。字の大きさは、css が文字数(--n)と、前に付ける印の有無から決める。 */
export const named = (name, lead = "", tail = "") => `<b${lead ? ' class="led"' : ""} style="--n:${[...name].length}">${lead}${esc(name)}${tail && `<wbr>${tail}`}</b>`;

const COPIED_MS = 1500;
/** 文を写し、写せたかを返す。Safari は押した処理の中で頼まないと断るので、通信を待つ文(Promise)も、待たずにそのまま渡す。 */
async function copyText(text) {
  const blob = (found) => { if (!found) throw new Error("写す文が無い"); return new Blob([found], {type: "text/plain"}); };
  try {
    if (window.ClipboardItem) await navigator.clipboard.write([new ClipboardItem({"text/plain": Promise.resolve(text).then(blob)})]);
    else await navigator.clipboard.writeText(await text);
    return true;
  } catch { return false; }
}
/** 押すと text() の返した文を写すボタン。text() が空を返したら写さない。 */
export function copyKey(label, text, tone = "quiet") {
  const key = html(`<button type="button" class="key ${tone}">${label}</button>`);
  key.addEventListener("click", async () => {
    key.disabled = true;
    const found = text(), copied = await copyText(found);
    key.disabled = false;
    if (!await found) return;
    key.textContent = copied ? "コピーしました" : "コピーできませんでした";
    setTimeout(() => { key.textContent = label; }, COPIED_MS);
  });
  return key;
}

const ALL_LETTERS = "https://fonts.googleapis.com/css2?family=Zen+Kaku+Gothic+New:wght@700&family=Zen+Old+Mincho:wght@900&display=swap";
/** 利用者が付けた名前を出すページで呼ぶ。サイトの書体(css/fonts.css)に入れていない字も、同じ書体で出す。 */
export function allLetters() {
  if (document.querySelector(`link[href="${ALL_LETTERS}"]`)) return;
  document.head.append(Object.assign(document.createElement("link"), {rel: "stylesheet", href: ALL_LETTERS}));
}

/** 横長と縦長で組み方が替わる境(css/site.css の @media と同じ値)。 */
export const NARROW = matchMedia("(max-width: 860px)");
export const narrow = () => NARROW.matches;

/** 動きを減らす設定の端末。 */
export const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
export const ease = (t) => (t < 0.5 ? 2 * t * t : 1 - (-2 * t + 2) ** 2 / 2);
export function run(ms, step) {
  return new Promise((done) => {
    if (still) { step(1); done(); return; }
    const from = performance.now();
    const tick = () => { const t = Math.min((performance.now() - from) / ms, 1); step(t); t < 1 ? requestAnimationFrame(tick) : done(); };
    tick();
  });
}

/** ページを離れるときに片付けるもの。 */
let leaving = [];
export const onLeave = (clean) => leaving.push(clean);
export function leave() { for (const clean of leaving.splice(0)) clean(); }
