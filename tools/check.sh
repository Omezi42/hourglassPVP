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

if [ "${1:-}" = "--all" ]; then
  FILES=$(git ls-files 'scripts/*.gd' 'tools/*.gd' 'tools/**/*.gd')
else
  FILES=$( (git diff --name-only; git diff --cached --name-only; git ls-files --others --exclude-standard) | sort -u | grep '\.gd$' | while read -r f; do [ -f "$f" ] && echo "$f"; done)
fi

# 起動時に裏で読み込むスクリプトの順番(Architecture.md 4.0.6節)。古くても壊れはしないが、毎回書き直す。
# 対局画面の輪が型・preload で起動経路へ漏れていたら失敗する。
load_order_status=0
"$GODOT" --headless --path . --script res://tools/gen_script_load_order.gd > logs/check_load_order.log 2>&1 || load_order_status=1
FILES=$( (echo "$FILES"; git status --porcelain scripts/boot/script_load_order.gd | awk '{print $2}') | grep . | sort -u)

status=0
if [ $load_order_status -ne 0 ]; then
  echo "== script load order: NG"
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
  timeout "$GODOT_TIMEOUT" "$GODOT" --headless --path . --import > logs/check_import.log 2>&1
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
# 一度に走らせるのは CPU の数までに抑え、2回に分ける。
run_apart() {
  local name=$1; shift
  local home="$ROOT/logs/user_$name"
  mkdir -p "$home"
  APPDATA="$(cygpath -w "$home")" timeout "$GODOT_TIMEOUT" "$GODOT" --headless --path . "$@" > "logs/check_$name.log" 2>&1
}

# 通ったと書いてあり、エラーが1つも無いことを見る。
report() {
  local name=$1 passed=$2 log="logs/check_$1.log"
  echo "$name: $(grep -E "$passed|FAILED|SCRIPT ERROR|Parse Error" "$log" | head -20)"
  grep -q "$passed" "$log" || status=1
  if grep -qE "FAILED|SCRIPT ERROR|Parse Error" "$log"; then status=1; fi
}

# 効果の連鎖の総当たりだけで3分かかるため、出すカードで組に分ける(全組で全部になる)。
CHAIN_SHARDS=4
TESTS=res://tools/tests
echo "== headless tests"
PARTS="rules screens online"
for part in $PARTS; do run_apart "tests_$part" --script $TESTS/run_tests.gd -- --part="$part" & done
for ((i = 0; i < CHAIN_SHARDS; i++)); do
  PARTS="$PARTS chain$i"
  run_apart "tests_chain$i" --script $TESTS/run_tests.gd -- --part=chain --shard="$i/$CHAIN_SHARDS" &
done
wait
for part in $PARTS; do report "tests_$part" "tests passed"; done

# 誘導対局の通し / 対局の操作(引く・押す・取り消す)の横と縦 / 初回起動の直行 / 起動シーン / 待機・関門・デッキ・窓・図鑑・ショップの合格基準 / 起動スモーク。
echo "== screens"
run_apart flow --script $TESTS/tutorial_flow_smoke.gd &
# 監査は、待つ時間を実時間で測る。CPUのスレッドより多くを同時に走らせると遅れて落ちるので、2組に分ける。
(
  run_apart gesture_landscape --script $TESTS/match_gesture_smoke.gd -- landscape &
  run_apart gesture_portrait --script $TESTS/match_gesture_smoke.gd -- portrait &
  run_apart wait_landscape --script $TESTS/wait_ui_audit.gd -- landscape &
  run_apart wait_portrait --script $TESTS/wait_ui_audit.gd -- portrait &
  run_apart first --script $TESTS/first_launch_smoke.gd &
  run_apart boot --script $TESTS/boot_smoke.gd &
  run_apart smoke --quit-after 60 &
  wait
  run_apart solo_ui --script $TESTS/solo_ui_audit.gd &
  run_apart deck_ui --script $TESTS/deck_ui_audit.gd &
  run_apart window_ui --script $TESTS/window_ui_audit.gd &
  run_apart almanac_landscape --script $TESTS/almanac_ui_audit.gd -- landscape &
  run_apart almanac_portrait --script $TESTS/almanac_ui_audit.gd -- portrait &
  run_apart shop_landscape --script $TESTS/shop_ui_audit.gd -- landscape &
  run_apart shop_portrait --script $TESTS/shop_ui_audit.gd -- portrait &
  wait
) &
wait
report flow "tutorial flow passed"
report gesture_landscape "match gesture passed"
report gesture_portrait "match gesture passed"
report wait_landscape "wait ui audit passed"
report wait_portrait "wait ui audit passed"
report first "first launch passed"
report boot "boot smoke passed"
report solo_ui "solo ui audit passed"
report deck_ui "deck ui audit passed"
report window_ui "window ui audit passed"
report almanac_landscape "almanac ui audit passed"
report almanac_portrait "almanac ui audit passed"
report shop_landscape "shop ui audit passed"
report shop_portrait "shop ui audit passed"
grep -hE "^(landscape|portrait)[/:]" logs/check_solo_ui.log logs/check_deck_ui.log logs/check_window_ui.log | head -20
if grep -E "SCRIPT ERROR|Parse Error|Failed to load" logs/check_smoke.log | head -10 | grep .; then
  status=1
else
  echo "smoke: ok"
fi

[ $status -eq 0 ] && echo "== ALL OK" || echo "== NG (logs/check_*.log)"
exit $status
