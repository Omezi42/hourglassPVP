#!/usr/bin/env bash
# カードの能力の実演(図鑑と同じもの。本物の対局画面の切り抜き)をMP4にする。
#   tools/discord/build_effect_video.sh drill        # 1枚
#   tools/discord/build_effect_video.sh              # 全カード
# 出力: functions/data/effect_videos/<id>.mp4(コミットし、jsDelivr経由で /card と
# 正午のカードスポットライトが読む。Architecture.md 10.14節)
#
# GIFでなくMP4にするのは、盤面の数字が読める大きさ・色数でもGIFの1/10程度の大きさに収まるため。
# 実際にレンダリングしたピクセルを読むため --headless では動かない。
set -euo pipefail
GODOT="${GODOT:-C:/Users/omezi/Documents/Godot_v4.6.2-stable_win64_console.exe}"
FRAMES="scratchpad/fx"
OUT_DIR="functions/data/effect_videos"
FPS=30
# 画質(x264 の CRF。小さいほど高画質で大きい)。
CRF=23
# 録りきれずに固まったときの打ち切り(1枚あたりの秒)。
TIMEOUT=90
# 同時に動かすGodotの数と、1回の起動で続けて録る枚数。
JOBS="${JOBS:-3}"
BATCH="${BATCH:-8}"
export GODOT FRAMES OUT_DIR FPS CRF TIMEOUT

# 渡したカードを1回の起動で録る。録れなかったカードは前の動画を残し、失敗を返す。
# 同時に録っても混ざらないよう、コマは起動ごとの置き場所へ書く。
record_batch() {
  local dir="$FRAMES/$1" card crop start end w h x y failed=0
  mkdir -p "$dir"
  rm -f "${dir:?}"/*.png "${dir:?}"/*.wav "${dir:?}"/info.txt
  # 固定デルタで書き出すため --write-movie と --fixed-fps は必須。
  # 録り終えた後の終了時に落ちることがあるため、成否は終了コードでなく info.txt の行で見る。
  timeout $((TIMEOUT * ($# + 1))) "$GODOT" --path . --write-movie "$dir/f.png" --fixed-fps "$FPS" \
    res://tools/record_effect_video.tscn -- "$dir/info.txt" "$@" >"$dir/log.txt" 2>&1 || true
  if grep -q "SCRIPT ERROR" "$dir/log.txt"; then
    echo "NG $*(スクリプトエラー。$dir/log.txt)" >&2
    return 1
  fi
  crop=$(sed -n 1p "$dir/info.txt" | tr -d '\r')
  read -r w h x y <<<"$(echo "$crop" | tr 'x+' '  ')"
  for card in "$@"; do
    read -r start end <<<"$(tr -d '\r' <"$dir/info.txt" | awk -v id="$card" '$1 == id {print $2, $3}')"
    if [ -z "$end" ] || ! ffmpeg -nostdin -loglevel error -y -framerate "$FPS" -start_number "$start" \
      -i "$dir/f%08d.png" -frames:v $((end - start)) \
      -vf "crop=$w:$h:$x:$y,scale=trunc(iw/2)*2:trunc(ih/2)*2" \
      -c:v libx264 -crf "$CRF" -preset slow -pix_fmt yuv420p -movflags +faststart -an "$OUT_DIR/$card.mp4"; then
      echo "NG $card($dir/log.txt)" >&2
      failed=1
      continue
    fi
    printf '%s (%.0f KB)\n' "$OUT_DIR/$card.mp4" "$(stat -c%s "$OUT_DIR/$card.mp4" | awk '{print $1/1024}')"
  done
  rm -f "${dir:?}"/*.png "${dir:?}"/*.wav
  [ "$failed" -eq 0 ] || return 1
  rm -f "${dir:?}"/info.txt "${dir:?}"/log.txt
  rmdir "$dir"
}
export -f record_batch

if [ "$#" -gt 0 ]; then
  IDS="$*"
else
  # Windows版Pythonの標準出力はCRLFになるため \r を落とす
  IDS=$(python tools/list_card_ids.py | tr -d '\r')
fi

mkdir -p "$FRAMES" "$OUT_DIR"
# 1枚でも失敗すれば、残りを録り終えてから0以外で終わる。
printf '%s\n' $IDS | xargs -P "$JOBS" -n "$BATCH" bash -c 'record_batch "$@"' _
