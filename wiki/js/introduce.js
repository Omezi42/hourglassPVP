// デッキを紹介する(GameDesign.md 32章 / Architecture.md 10.21節)。送るのは Cloud Functions の wikiDeckIntro。
import {currentUser, idToken} from "./auth.js";
import {paletteOf} from "./data.js";
import {allLetters, esc, fold, html, named} from "./dom.js";
import {UNREADABLE, chip, deskStage, fillChips, ground, leaderOf, notice, waitFor} from "./dunes.js";
import {authedDoc, authedQuery} from "./firestore.js";

const TITLE = "デッキを紹介する";
const INTRO_URL = "https://us-central1-hourglasspvp.cloudfunctions.net/wikiDeckIntro";
const DECK_SIZE = 30, COMMENT_MAX_LENGTH = 200, DEFAULT_DECK_NAME = "デッキ";
const NOT_LINKED = "Discordの #デッキを紹介する で「アカウント連携」を押すと紹介できます";

async function isLinked(uid) {
  const found = await authedQuery({
    from: [{collectionId: "discord_links"}],
    where: {fieldFilter: {field: {fieldPath: "uid"}, op: "EQUAL", value: {stringValue: uid}}},
    limit: 1,
  });
  return found && found.length > 0;
}

/** 30枚そろったデッキを、ゲームのデッキ一覧の添字つきで返す。 */
const completeDecks = (player) => (player.decks ?? []).map((deck, index) => ({index, name: deck.name || DEFAULT_DECK_NAME, ids: deck.ids ?? []})).filter((deck) => deck.ids.length === DECK_SIZE);

async function send(index, comment) {
  const token = await idToken();
  if (!token) return "ログインが切れました。もう一度ログインしてください";
  const response = await fetch(INTRO_URL, {
    method: "POST",
    headers: {"Authorization": `Bearer ${token}`, "Content-Type": "application/json"},
    body: JSON.stringify({index, comment}),
  }).catch(() => null);
  if (!response) return "通信に失敗しました。接続を確認してください";
  const body = await response.json().catch(() => ({}));
  return body.message || "紹介できませんでした";
}

export async function introducePage(root, today) {
  allLetters();
  const p = paletteOf(today), {uid} = currentUser();
  const [linked, player] = await waitFor(root, p, TITLE, Promise.all([isLinked(uid), authedDoc(`players/${uid}`)])).catch(() => [null, null]);
  if (linked === null || !player) { notice(root, p, TITLE, UNREADABLE); return; }
  if (!linked) { notice(root, p, TITLE, NOT_LINKED); return; }
  const decks = completeDecks(player), faceOf = (deck) => leaderOf(deck.ids) ?? today;
  if (!decks.length) { notice(root, p, TITLE, "30枚そろったデッキは、まだありません"); return; }

  let picked = decks[0];
  const show = deskStage(root, p, `<form class="desk"><h1>${fold(TITLE)}</h1><p class="soft">${fold("選んだデッキを、コメントを添えて Discord の #デッキ紹介 へ投稿する。")}</p>
    <label>コメント<textarea name="comment" rows="4" maxlength="${COMMENT_MAX_LENGTH}" placeholder="書かなくても投稿できる"></textarea><small>${COMMENT_MAX_LENGTH}字まで</small></label>
    <div class="keys"><button class="key">紹介する</button></div><p class="say" role="status"></p></form>`, faceOf(picked), picked.name);
  const list = html(`<section class="wide"><h2>紹介するデッキ</h2><p class="hint">${fold("30枚そろったデッキだけが並ぶ。")}</p><ul class="decks">${decks.map((deck, i) => `<li><button data-at="${i}" aria-pressed="${!i}">${chip(faceOf(deck))}${named(deck.name)}</button></li>`).join("")}</ul></section>`);
  ground(root, p).append(list);
  fillChips(list, 128, p);
  list.addEventListener("click", (event) => {
    const button = event.target.closest("[data-at]");
    if (!button) return;
    picked = decks[+button.dataset.at];
    for (const other of list.querySelectorAll("[data-at]")) other.setAttribute("aria-pressed", other === button);
    show(faceOf(picked), picked.name);
  });

  const form = root.querySelector("form"), submit = form.querySelector(".key"), say = form.querySelector(".say");
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    submit.disabled = true;
    say.textContent = "";
    say.innerHTML = fold(await send(picked.index, form.elements.comment.value));
    submit.disabled = false;
  });
}
