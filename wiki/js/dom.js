// 画面を組む小さな道具。
export function el(tag, attrs = {}, children = []) {
  const node = document.createElement(tag);
  for (const [key, value] of Object.entries(attrs)) {
    if (key === "text") node.textContent = value;
    else node.setAttribute(key, value);
  }
  for (const child of children) node.append(child);
  return node;
}

/** 文字列のHTMLから要素を1つ作る。データを差し込むときは esc() を通す。 */
export function html(markup) {
  const template = document.createElement("template");
  template.innerHTML = markup.trim();
  return template.content.firstElementChild;
}
export const esc = (text) => String(text).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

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
