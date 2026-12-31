#!/usr/bin/env bash
# 変更後の検証を1コマンドにまとめる: 読み込み順の生成 → gdformat → gdlint → ヘッドレステスト → 誘導対局の通し → 対局の操作の通し → 初回起動の直行 → 起動シーンの通し → 関門とデッキの画面の監査 → 起動スモーク。
# 引数なし: git で変更のある .gd だけを整形・lint する。 --all: scripts/ と tools/ の全 .gd。
# 出力は要点だけに絞る(ログ全文は logs/check_*.log)。
set -u
GODOT="${GODOT:-C:/Users/omezi/Documents/Godot_v4.6.2-stable_win64_console.exe}"
# 1回の実行の上限(秒)。コンパイルに失敗したスクリプトは quit() まで届かず終わらないため。
GODOT_TIMEOUT="${GODOT_TIMEOUT:-600}"
PY_SCRIPTS="C:/Users/omezi/AppData/Roaming/Python/Python314/Scripts"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
mkdir -p logs

# 同じフォルダで2本が同時に走ると、logs/ を取り合って結果を読み違え、CPU も二重に使う。前の1本が終わるまで待つ。
LOCK=logs/check.lock
waited=""
until mkdir "$LOCK" 2>/dev/null; do
  owner=$(cat "$LOCK/pid" 2>/dev/null)
  if [ -n "$owner" ] && ! kill -0 "$owner" 2>/dev/null; then
    rm -rf "$LOCK"
    continue
  fi
  [ -n "$waited" ] || echo "== 別の check.sh が終わるのを待っている (pid $owner)"
  waited=1
  sleep 2
done
echo $$ > "$LOCK/pid"
trap 'rm -rf "$LOCK"' EXIT

if [ "${1:-}" = "--all" ]; then
  FILES=$(git ls-files 'scripts/*.gd' 'tools/*.gd' 'tools/**/*.gd')
else
  FILES=$( (git diff --name-only; git diff --cached --name-only; git ls-files --others --exclude-standard) | sort -u | grep '\.gd$' | while read -r f; do [ -f "$f" ] && echo "$f"; done)
fi

# 起動時に裏で読み込むスクリプトの順番(Architecture.md 4.0.6節)。古くても壊れはしないが、毎回書き直す。
# 対局画面の輪が型・preload で起動経路へ漏れていたら失敗する。
load_order_status=0
"$GODOT" --headless --path . --script res://tools/gen_script_load_order.gd > logs/check_load_order.log 2>&1 || load_order_status=$?
FILES=$( (echo "$FILES"; git status --porcelain scripts/boot/script_load_order.gd | awk '{print $2}') | grep . | sort -u)

status=0
if [ $load_order_status -ne 0 ]; then
  echo "== script load order: NG (終了コード $load_order_status)"
  grep -A20 "leaks" logs/check_load_order.log
  status=1
fi
if [ -n "$FILES" ]; then
  echo "== gdformat/gdlint ($(echo "$FILES" | wc -l) files)"
  "$PY_SCRIPTS/gdformat.exe" $FILES >/dev/null 2>&1 || true
  "$PY_SCRIPTS/gdlint.exe" $FILES > logs/check_lint.log 2>&1 || { status=1; cat logs/check_lint.log; }
else
  echo "== gdformat/gdlint: 変更された .gd なし"
fi

# class_name の登録(.godot はgit管理外)が古いと、テストはコンパイルに失敗したまま一部だけ走り、
# 関係ないテストの名前が付いたエラーを残して終わらずに固まる。足りなければ登録し直す。
CLASS_CACHE=.godot/global_script_class_cache.cfg
missing=$(git ls-files -co --exclude-standard 'scripts/*.gd' 'tools/*.gd' 'tools/**/*.gd' | xargs grep -h '^class_name ' | awk '{print $2}'   | while read -r c; do grep -q "\"class\": &\"$c\"" "$CLASS_CACHE" 2>/dev/null || echo "$c"; done)
if [ -n "$missing" ]; then
  echo "== class_name の登録を更新 ($(echo "$missing" | wc -l) 件)"
  # 取り込みは終わり際に落ちても済んでいることがあり(Pitfalls.md)、済んでいなければ後のテストが落ちる。知らせるだけにする。
  timeout "$GODOT_TIMEOUT" "$GODOT" --headless --path . --import > logs/check_import.log 2>&1 \
    || echo "== 警告: --import が終了コード $? で終わった (logs/check_import.log)"
fi

# ポリゴン系の描画は ShapePaint を通す(Web版で描き直すたびにGLの番号を使い捨て、メモリが積み上がるため。Pitfalls.md)。
echo "== polygon draw guard"
POLY_CALLS=$(grep -rnE "\b(draw_colored_polygon|draw_polygon|draw_polyline|draw_polyline_colors|draw_arc|draw_circle|draw_dashed_line|draw_multiline|canvas_item_add_polygon|canvas_item_add_polyline|canvas_item_add_multiline|canvas_item_add_triangle_array|canvas_item_add_circle)\(" scripts --include=*.gd | grep -v "scripts/ui/styles/shape_paint.gd")
if [ -n "$POLY_CALLS" ]; then
  echo "$POLY_CALLS" | head -20
  echo "ポリゴン系の draw_* は ShapePaint の同名の関数へ置き換える"
  status=1
else
  echo "ok"
fi

# 画面の色の直書き(数字・#で書いた Color)は UiPalette へ寄せる。数は減らすだけにし、増えたら落とす。
# 意図して減らしたら tools/color_literal_limit.txt の数を下げる。
echo "== color literal guard"
COLOR_LIMIT=$(cat tools/color_literal_limit.txt)
COLOR_COUNT=$(grep -rnoE "\bColor\((\s*[0-9.]|\"#)" scripts/ui --include=*.gd | grep -v "scripts/ui/styles/ui_palette.gd" | wc -l)
if [ "$COLOR_COUNT" -gt "$COLOR_LIMIT" ]; then
  echo "scripts/ui の色の直書きが $COLOR_COUNT 件(上限 $COLOR_LIMIT)。UiPalette の名前を使う"
  status=1
else
  echo "ok ($COLOR_COUNT / $COLOR_LIMIT)"
fi

# 器の形の記述を直して、データを作り直し忘れたもの(Architecture.md 10.19節)。
echo "== hourglass forms"
python tools/check_forms.py || status=1

# 以下は互いに関わらないので、組ごとに user:// を分けて同時に回す(順に回すと6分かかるため)。
run_apart() {
  local name=$1; shift
  local home="$ROOT/logs/user_$name"
  mkdir -p "$home"
  rm -f "logs/check_$name.code"
  APPDATA="$(cygpath -w "$home")" timeout "$GODOT_TIMEOUT" "$GODOT" --headless --path . "$@" > "logs/check_$name.log" 2>&1
  echo $? > "logs/check_$name.code"
}

# 合格の行を出した後で落ちても通らないように、終わり方も見る(終わり際の Segmentation fault は行からは分からない)。
ended_well() {
  local name=$1 code
  code=$(cat "logs/check_$name.code" 2>/dev/null)
  case "$code" in
    0) return 0 ;;
    124) echo "  $name: 時間切れ (${GODOT_TIMEOUT}秒)" ;;
    "") echo "  $name: 終了コードが残っていない" ;;
    *) echo "  $name: 異常終了 (終了コード $code)" ;;
  esac
  return 1
}

# 通ったと書いてあり、エラーが1つも無く、ふつうに終わったことを見る。
report() {
  local name=$1 passed=$2 log="logs/check_$1.log"
  local errors="FAILED|SCRIPT ERROR|Parse Error|Parent node is busy|CrashHandlerException"
  echo "$name: $(grep -E "$passed|$errors" "$log" | head -20)"
  grep -q "$passed" "$log" || status=1
  if grep -qE "$errors" "$log"; then status=1; fi
  ended_well "$name" || status=1
}

# 長いテストの組を先に、画面の検査をその後ろへ続けて、1つの列に `SLOTS` 本ずつ流す。
# 監査は待つ時間を実時間で測るため、CPUのスレッドより多くを同時に走らせると遅れて落ちる。
SLOTS=8
queue() {
  while [ "$(jobs -rp | wc -l)" -ge $SLOTS ]; do wait -n; done
  run_apart "$@" &
}

# 効果の連鎖の総当たりだけで3分かかるため、出すカードで組に分ける(全組で全部になる)。
CHAIN_SHARDS=4
TESTS=res://tools/tests
PARTS="rules screens online"
for ((i = 0; i < CHAIN_SHARDS; i++)); do
  queue "tests_chain$i" --script $TESTS/run_tests.gd -- --part=chain --shard="$i/$CHAIN_SHARDS"
done
for part in $PARTS; do queue "tests_$part" --script $TESTS/run_tests.gd -- --part="$part"; done
for ((i = 0; i < CHAIN_SHARDS; i++)); do PARTS="$PARTS chain$i"; done

# 誘導対局の通し / 対局の操作(引く・押す・取り消す)/ 初回起動の直行 / 遊び方からの行き来 / 対局の入口と出口の行き来 / 起動シーン / 各画面の合格基準 / 起動スモーク。

# 長いものから流す(最後に1本だけ残ると、その間ほかのスレッドが空くため)。
queue tutorial_large --script $TESTS/tutorial_ui_audit.gd -- landscape large
queue first --script $TESTS/first_launch_smoke.gd
queue learn --script $TESTS/learn_path_smoke.gd
queue path --script $TESTS/match_path_smoke.gd
queue boot --script $TESTS/boot_smoke.gd
for screen in home choice puzzle room go send; do queue "press_$screen" --script $TESTS/${screen}_press_smoke.gd; done
queue flow --script $TESTS/tutorial_flow_smoke.gd
for side in landscape portrait; do
  queue "gesture_$side" --script $TESTS/match_gesture_smoke.gd -- $side
done
for screen in wait room rank stats almanac shop account puzzle rule dict tutorial; do
  for side in landscape portrait; do
    queue "${screen}_$side" --script $TESTS/${screen}_ui_audit.gd -- $side
  done
done
for screen in solo deck window; do
  queue "${screen}_ui" --script $TESTS/${screen}_ui_audit.gd
done
queue smoke --quit-after 60
wait
echo "== headless tests"
for part in $PARTS; do report "tests_$part" "tests passed"; done
echo "== screens"
report flow "tutorial flow passed"
report tutorial_large "tutorial ui audit passed"
report first "first launch passed"
report learn "learn path passed"
report path "match path passed"
report boot "boot smoke passed"
for screen in home choice puzzle room go send; do report "press_$screen" "press smoke passed"; done
for side in landscape portrait; do
  report "gesture_$side" "match gesture passed"
  for screen in wait room rank stats almanac shop account puzzle rule dict tutorial; do
    report "${screen}_$side" "$screen ui audit passed"
  done
done
for screen in solo deck window; do
  report "${screen}_ui" "$screen ui audit passed"
done
grep -hE "^(landscape|portrait)[/:]" logs/check_solo_ui.log logs/check_deck_ui.log logs/check_window_ui.log | head -20
smoke_errors=$(grep -E "SCRIPT ERROR|Parse Error|Failed to load|CrashHandlerException" logs/check_smoke.log | head -10)
[ -z "$smoke_errors" ] || echo "$smoke_errors"
if ended_well smoke && [ -z "$smoke_errors" ]; then
  echo "smoke: ok"
else
  status=1
fi

[ $status -eq 0 ] && echo "== ALL OK" || echo "== NG (logs/check_*.log)"
exit $status
