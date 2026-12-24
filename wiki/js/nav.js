// ページの移り変わり。読み直さずに中身だけを替え、戻ったときは送っていた位置へ戻す。
const REST_MS = 250;
let show = () => {};
let resting = 0;

/** app.js が、URLを見てページを出す関数を渡す。 */
export function startNav(render) {
  show = render;
  history.scrollRestoration = "manual";
  addEventListener("popstate", () => show(history.state?.y ?? null));
  addEventListener("scroll", () => {
    clearTimeout(resting);
    resting = setTimeout(() => history.replaceState({...history.state, y: scrollY}, ""), REST_MS);
  }, {passive: true});
  document.addEventListener("click", (event) => {
    const link = event.target.closest?.("a[href]");
    if (!link || event.defaultPrevented || event.button || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    if (link.target || link.origin !== location.origin || link.hasAttribute("download")) return;
    event.preventDefault();
    go(link.href);
  });
}

export function go(url) {
  clearTimeout(resting);
  history.replaceState({...history.state, y: scrollY}, "");
  history.pushState(null, "", url);
  show(null);
}

/** 開いているページのまま、URLだけを書き換える(絞り込みを残す)。 */
export const keepUrl = (url) => history.replaceState(history.state, "", url);
