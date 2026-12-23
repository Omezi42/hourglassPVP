"""形の記述(tools/forms/{id}.py)をゲームが読むデータにする(Architecture.md 10.19節)。

    python tools/forms/build.py            全部
    python tools/forms/build.py bell gust  指定したカードだけ

どのカードも data/hourglass_forms/{id}.tres を1つ出す。記述に GLASS があるものは器、無いものは砂術。
砂術は紋章だけを持ち、代わりに assets/spells/{id}.png(模様までの距離の絵)を出す。

出したものには、記述・道具・砂の色の行から求めたハッシュを控える。食い違いは tools/check_forms.py が見つける。
"""

import base64
import gzip
import hashlib
import importlib.util
import json
import math
import os
import pathlib
import re
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE))

import form_lib

GODOT = os.environ.get("GODOT", "C:/Users/omezi/Documents/Godot_v4.6.2-stable_win64_console.exe")
FORM_DIR = ROOT / "data" / "hourglass_forms"
SPELL_DIR = ROOT / "assets" / "spells"
SAND_TABLE = ROOT / "data" / "hourglass_sands.tres"
TOOLS = ("form_lib", "build")

# --- 砂の面の表。式は HourglassVessel と glass.gdshader の surface() と対になっている。
## 砂の量の刻み(0〜1 を等分)と、傾きの刻み(度。まっすぐ立つ前後だけ山の形が急に変わるので細かい)。
RATES = 17
TURNS = (0, 6.5, 13, 19.5, 32, 46, 60, 75, 90, 105, 120, 134, 148, 160.5, 167, 173.5, 180)
## 満杯のとき部屋のどこまで砂が入るか。
FULL = 0.90
## 下の部屋の砂の山の高さ(少ない → 多い)と、流れているあいだの上の部屋のくぼみ。
HEAP = (0.52, 0.16)
HEAP_FADE = 1.6
HEAP_TURN_FADE = 3.0
FUNNEL = -0.10
## ガラスの厚み。首の近くは細いので薄くする。
WALL = 7.0
NECK_WALL = 0.6
NECK_STEPS = 3
POINT_STEP = 5.0
## 表は 1/64 刻みの16ビット整数で持つ。
LEVEL_SCALE = 64

# --- 砂術の模様の距離の絵。戻す式は card_face.gdshader の mark_distance() と対になっている。
## 絵の1画素が設計図のいくつぶんか。
SDF_PIXEL = 2
## 距離を何画素ぶんまで持つか(0〜255 の片側 120 段)。
SDF_RANGE = 80
SDF_STEPS = 120


def ids():
    return sorted(p.stem for p in HERE.glob("*.py") if p.stem not in TOOLS)


def sand_row(card_id):
    """砂の色の表の1行。(文字列, 色, 質感)"""
    for line in SAND_TABLE.read_text(encoding="utf8").splitlines():
        if line.startswith('"%s": {' % card_id):
            rgb = re.search(r'"sand": \[([^\]]*)\]', line)[1]
            texture = re.search(r'"texture": "(\w+)"', line)
            return line, tuple(float(v) for v in rgb.split(",")), texture[1] if texture else "sand"
    raise SystemExit("%s の砂の色が data/hourglass_sands.tres に無い" % card_id)


def source_hash(card_id):
    digest = hashlib.sha1()
    for name in (*TOOLS, card_id):
        digest.update((HERE / (name + ".py")).read_bytes().replace(b"\r", b""))
    digest.update(sand_row(card_id)[0].rstrip(",").encode("utf8"))
    return digest.hexdigest()


def load(card_id):
    """(形, 器かどうか)"""
    spec = importlib.util.spec_from_file_location("form_" + card_id, HERE / (card_id + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    glass = getattr(module, "GLASS", None)
    form = form_lib.Form(sand_row(card_id)[1], **(glass or {}))
    module.draw(form)
    return form, glass is not None


# --- 砂の面 -----------------------------------------------------------------


def _room_points(widths, height):
    import numpy as np

    points = []
    for j in range(form_lib.WIDTH_STEPS):
        wall = WALL * (1.0 if j > NECK_STEPS else NECK_WALL)
        wide = max(widths[j] - wall, 0.5)
        y = height * (j + 0.5) / form_lib.WIDTH_STEPS
        x = -wide + 2.0
        while x < wide:
            points.append((x, y))
            x += POINT_STEP
    return np.array(points)


def _level(points, gravity, slope, rate):
    """割合 rate の砂が入ったときの、面の高さ(重力の向きに測る)。"""
    import numpy as np

    side = points @ np.array([-gravity[1], gravity[0]])
    depth = points @ np.array(gravity) - slope * (np.sqrt(side**2 + 60.0) - 7.7)
    depth.sort()
    at = len(depth) * (1.0 - rate * FULL) - 0.5
    return float(np.interp(at, np.arange(len(depth)), depth))


def heap_slope(rate, turn, liquid):
    if liquid:
        return 0.0
    still = min(max(1.0 - abs(math.sin(turn)) * HEAP_TURN_FADE, 0.0), 1.0)
    return (HEAP[0] + (HEAP[1] - HEAP[0]) * min(rate * HEAP_FADE, 1.0)) * still


def level_table(form, liquid):
    """上の部屋[傾き][量] → 下の部屋[傾き][量] → 流れているあいだの上の部屋[量] の順に並べる。"""
    room = _room_points(form_lib.bulb_widths(form.bulb), form.H)
    rates = [i / (RATES - 1) for i in range(RATES)]
    turns = [math.radians(t) for t in TURNS]
    values = []
    for up in (True, False):
        points = room * (1, -1) if up else room
        for turn in turns:
            gravity = (math.sin(turn), math.cos(turn))
            for rate in rates:
                slope = 0.0 if up else heap_slope(rate, turn, liquid)
                values.append(_level(points, gravity, slope, rate))
    values += [_level(room * (1, -1), (0.0, 1.0), FUNNEL, rate) for rate in rates]
    return b"".join(
        round(v * LEVEL_SCALE).to_bytes(2, "little", signed=True) for v in values
    )


# --- 書き出し ---------------------------------------------------------------


def _bytes(data):
    return 'PackedByteArray("%s")' % base64.b64encode(data).decode("ascii")


def _packed_svg(svg):
    """同じパスが何度も出てくる文字列なので、圧縮すると1/5ほどになる。"""
    return _bytes(gzip.compress(svg.encode("utf8"), 9, mtime=0))


def write_form(card_id, form, is_vessel):
    fields = {"mark": _packed_svg(form.mark_svg(is_vessel))}
    if is_vessel:
        liquid = sand_row(card_id)[2] == "liquid"
        widths = ", ".join("%g" % w for w in form_lib.bulb_widths(form.bulb))
        fields["back"] = _packed_svg(form.back_svg())
        fields["front"] = _packed_svg(form.front_svg())
        fields["glass_widths"] = "PackedFloat32Array(%s)" % widths
        fields["neck"] = "Vector2(%s, %s)" % (form.gx, form.gy)
        fields["room_height"] = str(float(form.H))
        fields["rings_as"] = '"%s"' % form.rings_as()
        fields["levels"] = _bytes(level_table(form, liquid))
    fields["source_hash"] = '"%s"' % source_hash(card_id)
    lines = [
        '[gd_resource type="Resource" script_class="HourglassFormData" load_steps=2 format=4]',
        "",
        '[ext_resource type="Script" path="res://scripts/data/hourglass_form_data.gd" id="script_form"]',
        "",
        "[resource]",
        'script = ExtResource("script_form")',
        *("%s = %s" % field for field in fields.items()),
    ]
    FORM_DIR.mkdir(parents=True, exist_ok=True)
    path = FORM_DIR / (card_id + ".tres")
    path.write_text("\n".join(lines) + "\n", encoding="utf8", newline="\n")


def rasterize(svgs, scale):
    """{名前: SVG} → {名前: 不透明度の配列}。ゲームと同じ描き手(Godot)に描かせる。"""
    import numpy as np
    from PIL import Image

    with tempfile.TemporaryDirectory() as tmp:
        job = pathlib.Path(tmp) / "job.json"
        job.write_text(json.dumps({"scale": scale, "svgs": svgs}), encoding="utf8")
        command = [GODOT, "--headless", "--path", str(ROOT)]
        command += ["--script", "res://tools/forms/rasterize.gd", "--", str(job), tmp]
        subprocess.run(command, check=True, timeout=120, stdout=subprocess.DEVNULL)
        return {
            name: np.array(Image.open(pathlib.Path(tmp) / (name + ".png")).convert("RGBA"))[..., 3]
            for name in svgs
        }


def write_spells(forms):
    import numpy as np
    from PIL import Image
    from scipy.ndimage import distance_transform_edt

    SPELL_DIR.mkdir(parents=True, exist_ok=True)
    marks = rasterize({k: f.pattern_svg() for k, f in forms.items()}, 1.0 / SDF_PIXEL)
    for card_id, alpha in marks.items():
        inside = alpha >= 128
        distance = distance_transform_edt(~inside) - distance_transform_edt(inside)
        value = np.clip(128 + distance * (SDF_STEPS / SDF_RANGE), 0, 255).astype("uint8")
        Image.fromarray(value).save(SPELL_DIR / (card_id + ".png"))


def main(wanted):
    spells = {}
    chosen = wanted or ids()
    for card_id in chosen:
        form, is_vessel = load(card_id)
        write_form(card_id, form, is_vessel)
        if not is_vessel:
            spells[card_id] = form
    if spells:
        write_spells(spells)
    print("器 %d 種、砂術 %d 種" % (len(chosen) - len(spells), len(spells)))


if __name__ == "__main__":
    main(sys.argv[1:])
