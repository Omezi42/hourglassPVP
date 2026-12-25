// ログイン(GameDesign.md 32章)。`#login` のページと、ログインの要るページの代わりに出す欄。
import {signIn} from "./auth.js";
import {paletteOf} from "./data.js";
import {fold} from "./dom.js";
import {deskStage} from "./dunes.js";
import {go} from "./nav.js";

const RETURN_KEY = "wiki_return";

/** 今のページを覚えてログインへ進む。 */
export function goToLogin() {
  try { sessionStorage.setItem(RETURN_KEY, location.pathname + location.hash); } catch { /* 覚えられなければ、ログインの後はトップへ */ }
  go("/#login");
}
function takeReturnPath() {
  try {
    const path = sessionStorage.getItem(RETURN_KEY);
    sessionStorage.removeItem(RETURN_KEY);
    return path?.startsWith("/") ? path : "/";
  } catch { return "/"; }
}

/** done は、ログインできたときに呼ぶ。渡さなければ、ここへ来る前のページへ戻る。 */
export function loginPage(root, today, done = () => go(takeReturnPath())) {
  deskStage(root, paletteOf(today), `<form class="desk"><h1>ログイン</h1><p class="soft">${fold("ゲームで登録したIDとパスワードでログインする。IDが無いときは、先にゲームのアカウント画面で登録する。")}</p>
    <label>ID<input type="text" name="id" autocomplete="username" maxlength="20" required></label><label>パスワード<input type="password" name="password" autocomplete="current-password" required></label>
    <div class="keys"><button class="key">ログイン</button></div><p class="say" role="alert"></p></form>`, today);
  const form = root.querySelector("form"), submit = form.querySelector(".key"), say = form.querySelector(".say");
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    submit.disabled = true;
    say.textContent = "";
    const refused = await signIn(form.elements.id.value, form.elements.password.value);
    if (!refused) { done(); return; }
    say.innerHTML = fold(refused);
    submit.disabled = false;
  });
}
