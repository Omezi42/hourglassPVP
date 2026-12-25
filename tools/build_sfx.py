"""効果音をコードで合成し assets/sfx/ へ書き出す(GameDesign.md 9章)。

音は「砂」と「器」の2つだけから組む。砂は CC0 の録音(tools/sfx_sources/、出所は assets/CREDITS.md)を
drift() で量だけ変えて使い、器は vessel() が素材と上に残った砂の割合で鳴らし分ける。
出力は 16bit / モノラルの WAV(部屋の響きも1本にして、乾いた音へ足す)。

合成の音は「励振(何がどう当たったか) → 共鳴(何が鳴るか) → 部屋」の順に組む。
正弦波を直接足すのではなく、叩いた力の形(撥の硬さ)を共鳴フィルタへ通すため、
硬く当たれば高い響きまで鳴り、柔らかく当たれば丸くなるという差が自然に出る。

音量は種類ごとの目標ラウドネス(finish() の第3引数)へ、モノラルにした後の音で揃える。乱数の種は音の名前から
決めるため、何度実行しても同じ音になり、1つを直しても他の音は変わらない。

    python tools/build_sfx.py [出力先] [名前の頭 ...]    # 名前を渡すと、その音だけ作り直す
"""
import os
import sys
import zlib
from math import gcd
from multiprocessing import Pool
import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
RNG = np.random.default_rng(42)
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
SOURCES = os.path.join(os.path.dirname(__file__), "sfx_sources")

# 素材ごとの倍音比。木の板は両端自由の梁、オルゴールの櫛歯は片持ち梁の理論値、
# 硝子は薄い殻の実測に近い値、真鍮の小鈴は手鈴の部分音(短3度の tierce を含む)。
WOOD = [1.0, 2.756, 5.404, 8.933]
GLASS = [1.0, 2.32, 4.25, 6.63, 9.38]
BRASS = [1.0, 1.19, 1.5, 2.0, 2.51, 3.01, 4.15]
TINE = [1.0, 6.267, 17.55]


def n_of(dur):
    return int(SR * dur)


def t_axis(dur):
    return np.arange(n_of(dur)) / SR


def at(buf, x, time, gain=1.0):
    i = int(SR * time)
    end = min(len(buf), i + len(x))
    if end > i:
        buf[i:end] += gain * x[: end - i]
    return buf


def pad(x, dur):
    n = n_of(dur)
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def lowpass(x, fc, order=2):
    return signal.sosfilt(signal.butter(order, fc, fs=SR, output="sos"), x)


def highpass(x, fc, order=2):
    return signal.sosfilt(signal.butter(order, fc, btype="high", fs=SR, output="sos"), x)


def bandpass(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


# ---- 実録音 ----

def rec(file, start=0.0, dur=None, fade_in=0.003, fade_out=0.05):
    """tools/sfx_sources/ の録音を、モノラル・44.1kHzにして [start, start+dur) を切り出す(最大振幅1)。"""
    x, sr = sf.read(os.path.join(SOURCES, file), always_2d=True)
    x = x.mean(axis=1)
    if sr != SR:
        g = gcd(sr, SR)
        x = signal.resample_poly(x, SR // g, sr // g)
    x = x[int(SR * start):]
    if dur is not None:
        x = pad(x, dur)
    x = x.copy()
    n_in, n_out = max(1, int(SR * fade_in)), max(1, int(SR * fade_out))
    x[:n_in] *= np.linspace(0, 1, n_in)
    x[-n_out:] *= np.linspace(1, 0, n_out) ** 2
    return x / (np.abs(x).max() + 1e-9)


def layer(base, x, rel_db, time=0.0):
    """x を base の音量から rel_db だけ下げた(上げた)大きさで、time 秒の位置へ重ねる。"""
    x = x * 10 ** ((loudness_db(base) + rel_db - loudness_db(x)) / 20)
    end = int(SR * time) + len(x)
    if end > len(base):
        base = np.pad(base, (0, end - len(base)))
    return at(base, x, time)


# ---- 励振 ----

def mallet(width):
    """撥が当たる力の形(面積1)。幅が狭い(硬い)ほど高い響きまで鳴らす。"""
    n = max(2, int(SR * width))
    m = 0.5 - 0.5 * np.cos(2 * np.pi * (np.arange(n) + 0.5) / n)
    return m / m.sum()


def scrape(dur, lo, hi):
    """接触の擦れ。硬い物どうしの当たりに一瞬の雑音を添える。"""
    return bandpass(RNG.standard_normal(n_of(dur)), lo, hi) * np.exp(-t_axis(dur) / (dur / 5))


def contact(dur, grit, grit_band):
    """当たった瞬間の擦れ。共鳴を通さず、そのまま表へ出す。"""
    if grit <= 0:
        return np.zeros(n_of(dur))
    g = scrape(0.012, *grit_band)
    return pad(grit * 0.5 * g / (np.abs(g).max() + 1e-9), dur)


# ---- 共鳴 ----

def resonate(exc, modes):
    """(周波数, 振幅, 減衰時定数) の共鳴フィルタの並びへ励振を通す。"""
    out = np.zeros_like(exc)
    for f, a, d in modes:
        if f >= SR * 0.45:
            continue
        w = 2 * np.pi * f / SR
        r = np.exp(-1.0 / (d * SR))
        out += a * signal.lfilter([np.sin(w)], [1, -2 * r * np.cos(w), r * r], exc)
    return out


def material(f0, ratios, amps, decay, damping, detune=0.006, pair_hz=0.0):
    """倍音比から共鳴の並びを作る。高い倍音ほど damping の冪で早く減衰する。
    pair_hz > 0 なら各倍音をわずかにずれた2本にし、硝子や鈴らしいうなりを持たせる。"""
    modes = []
    for r, a in zip(ratios, amps):
        f = f0 * r * (1 + RNG.uniform(-detune, detune))
        d = decay / r ** damping
        if pair_hz > 0:
            split = pair_hz * r ** 0.5
            modes += [(f - split / 2, a * 0.6, d), (f + split / 2, a * 0.5, d * 0.9)]
        else:
            modes.append((f, a, d))
    return modes


def wood(f0, decay):
    return material(f0, WOOD, [1.0, 0.45, 0.2, 0.08], decay, 1.1)


def glass(f0, decay):
    return material(f0, GLASS, [1.0, 0.55, 0.3, 0.16, 0.07], decay, 0.55, detune=0.004, pair_hz=1.6)


def brass(f0, decay):
    return material(f0, BRASS, [0.35, 0.18, 0.4, 1.0, 0.3, 0.25, 0.12], decay, 0.45, detune=0.002, pair_hz=0.9)


def strike(dur, modes, width, grit=0.0, grit_band=(2000, 9000)):
    return resonate(pad(mallet(width), dur), modes) + contact(dur, grit, grit_band)


# ---- 砂と破片 ----

def sand(dur, rate, lo, hi, shape, bands=7):
    """砂粒の流れ。まばらな打点を、高さの違う狭い帯域へ振り分けて鳴らす。
    粒ごとに違う高さで短く鳴るため、雑音を削っただけの「しゃー」にならず、さらさらと聞こえる。"""
    n = n_of(dur)
    t = np.arange(n) / SR
    dens = shape(t)
    hits = RNG.random(n) < rate / SR * dens
    amps = np.where(hits, RNG.uniform(0.2, 1.0, n) * np.sqrt(np.maximum(dens, 0)), 0.0)
    which = RNG.integers(0, bands, n)
    centers = np.geomspace(lo, hi, bands)
    out = np.zeros(n)
    for b, fc in enumerate(centers):
        train = np.where(which == b, amps, 0.0)
        out += signal.lfilter(*_reson(fc, 6.0), train)
    return out


def _reson(fc, q):
    w = 2 * np.pi * fc / SR
    r = np.exp(-w / (2 * q))
    return [np.sin(w)], [1, -2 * r * np.cos(w), r * r]


def shards(dur, count, lo, hi, spread, decay=(0.015, 0.05)):
    """散る硝子片。1片ごとに高さの違う小さな硝子を鳴らし、跳ねながら間遠になる。"""
    x = np.zeros(n_of(dur))
    for _ in range(count):
        time = RNG.exponential(spread)
        if time >= dur - 0.05:
            continue
        f = np.exp(RNG.uniform(np.log(lo), np.log(hi)))
        d = RNG.uniform(*decay)
        piece = strike(0.15, material(f, GLASS[:3], [1, .5, .2], d, 0.6, detune=0.02), 0.00015)
        at(x, piece, time, RNG.uniform(0.25, 1.0) * np.exp(-time / (spread * 2)))
    return x


def thump(dur, f0, f1, decay, width=0.004):
    """重い物が当たる低い胴鳴り。当たった直後に少し高く、すぐ沈む。"""
    t = t_axis(dur)
    f = f1 + (f0 - f1) * np.exp(-t / 0.03)
    ph = 2 * np.pi * np.cumsum(f) / SR
    a = np.clip(t / width, 0, 1)
    return np.sin(ph) * a * np.exp(-t / decay)


def bubbles(dur, count, lo, hi, shape_peak):
    """泡が弾ける音。泡は弾けながら高さが上がる(Minnaert 共鳴)。"""
    x = np.zeros(n_of(dur))
    for _ in range(count):
        time = abs(RNG.normal(shape_peak, dur / 4))
        if time >= dur - 0.06:
            continue
        f0 = np.exp(RNG.uniform(np.log(lo), np.log(hi)))
        d = 0.012 + 3.0 / f0
        t = t_axis(0.06)
        f = f0 * (1 + 0.9 * t / d * 0.1)
        ph = 2 * np.pi * np.cumsum(f) / SR
        piece = np.sin(ph) * np.exp(-t / d) * np.clip(t / 0.0008, 0, 1)
        at(x, piece, time, RNG.uniform(0.3, 1.0))
    return x


# ---- 部屋 ----

ROOM_SEED = 7


def room_ir(rt60, dur):
    """小さな書斎ほどの部屋の響き(減衰する雑音1本)。高域ほど早く消える。"""
    rng = np.random.default_rng(ROOM_SEED)
    t = t_axis(dur)
    decay = np.exp(-6.91 * t / rt60)
    bright = rng.standard_normal(len(t)) * np.exp(-6.91 * t / (rt60 * 0.45))
    dark = lowpass(rng.standard_normal(len(t)), 2500) * decay
    ir = 0.5 * bright + dark
    for delay, g in [(0.011, 0.5), (0.017, 0.35), (0.023, 0.3), (0.031, 0.22)]:
        ir[int(SR * delay * rng.uniform(0.85, 1.15))] += g * 6
    ir[: int(SR * 0.006)] = 0
    return highpass(ir, 180) / np.sqrt((ir ** 2).sum())


ROOM = None


def roomify(x, wet):
    """乾いた音に部屋の響きを wet の量だけ足す。"""
    global ROOM
    if ROOM is None:
        ROOM = room_ir(0.45, 0.7)
    tail = n_of(0.5) if wet > 0 else 0
    dry = np.pad(x, (0, tail))
    if wet <= 0:
        return dry
    return dry + wet * signal.fftconvolve(dry, ROOM)[: len(dry)] * 3.0


# ---- 仕上げ ----

def fade_tail(x, ms=40):
    n = int(SR * ms / 1000)
    x = x.copy()
    x[..., -n:] *= np.linspace(1, 0, n) ** 2
    return x


def trim_silence(x, floor_db=-54):
    """聞こえない余韻を切る(容量を抑えるため)。"""
    level = np.abs(x)
    above = np.nonzero(level > 10 ** (floor_db / 20) * level.max())[0]
    end = min(len(x), above[-1] + n_of(0.03)) if len(above) else len(x)
    return x[:end]


def loudness_db(x):
    """短時間(50ms)の最大RMS。低域の聞こえにくさを粗く補うため150Hzの高域通過を掛けて測る。"""
    y = highpass(x, 150)
    w = int(SR * 0.05)
    if len(y) <= w:
        return 20 * np.log10(np.sqrt((y ** 2).mean()) + 1e-12)
    ms = signal.fftconvolve(y ** 2, np.ones(w) / w, "valid")
    return 10 * np.log10(ms.max() + 1e-12)


def finish(name, make, target_db, wet, rate=SR):
    global RNG
    RNG = np.random.default_rng(zlib.crc32(name.encode()))
    x = make()
    x = highpass(x - x.mean(), 40)
    x = fade_tail(trim_silence(roomify(x, wet)))
    x *= 10 ** ((target_db - loudness_db(x)) / 20)
    peak = np.abs(x).max()
    if peak > 0.89:  # -1dBFS を越えたら、音量より歪まないことを優先する
        x *= 0.89 / peak
    out = x if rate == SR else signal.resample_poly(x, rate, SR)
    sf.write(os.path.join(OUT, name + ".wav"), out.astype(np.float32), rate, subtype="PCM_16")
    print(f"{name:14s} {len(x)/SR:5.2f}s  loud={loudness_db(x):6.1f}dB  peak={20*np.log10(np.abs(x).max()):5.1f}dB")


# ---- 砂と器 ----
# 対局と画面の音は、砂と器の2つだけから組む(GameDesign.md 9章)。
# 砂は1種類の録音を高さ違いで重ね、mass(動く量)だけで変える。器は素材と、上に残った砂の割合で変わる。

BLEND_RATIOS = (1.0, 0.62, 0.38, 0.24)
_sand_beds = {}


def sand_bed(ratio):
    """砂時計の砂の録音を、粒の濃さをならして ratio 倍の高さにしたもの。"""
    if not _sand_beds:
        raw = rec("fs825859_Vrymaa.mp3", 0.8, 44.0, 0.05, 0.05)
        w = n_of(0.4)
        raw = raw / (np.sqrt(np.maximum(signal.fftconvolve(raw ** 2, np.ones(w) / w, "same"), 0)) + 1e-6)
        for r in BLEND_RATIOS:
            _sand_beds[r] = signal.resample_poly(raw, 100, int(100 * r))
    return _sand_beds[ratio]


def ease(t, a, b):
    k = np.clip((t - a) / max(b - a, 1e-6), 0, 1)
    return k * k * (3 - 2 * k)


def drift(dur, env, mass=0.4, lo=300, hi=12000):
    """砂のまとまった流れ。mass 0 = 数粒の細い砂 / 1 = 大きな山が動く。"""
    n = n_of(dur)
    t = np.arange(n) / SR
    weights = (1.0 - 0.55 * mass, 0.25 + 0.6 * mass, 0.9 * mass, 0.75 * mass ** 2)
    out = np.zeros(n)
    for ratio, w in zip(BLEND_RATIOS, weights):
        bed = sand_bed(ratio)
        i = RNG.integers(0, len(bed) - n)
        out += w * bed[i:i + n]
    # ゆっくりした揺れを足し、機械的な「しゃー」にしない。
    sway = lowpass(RNG.standard_normal(n), 14)
    sway = 1 + 0.35 * sway / (np.abs(sway).max() + 1e-9)
    return bandpass(out * sway * env(t), lo, hi, 1)


def splash(dur, decay, mass):
    """砂に物が落ちた瞬間の、短いしぶき。"""
    return drift(dur, lambda t: np.clip(t / 0.004, 0, 1) * np.exp(-t / decay), mass)


def grains(dur, count, lo, hi, first, step):
    """1粒ずつ聞き分けられる砂。"""
    x = np.zeros(n_of(dur))
    for i in range(count):
        f = np.exp(RNG.uniform(np.log(lo), np.log(hi)))
        grain = strike(0.06, wood(f, 0.010), 0.0002, 0.7, (3000, 11000))
        at(x, grain, first + step * i, RNG.uniform(0.6, 1.0))
    return x


def boom(dur, f0, f1, decay, width=0.004):
    """胴鳴り。スマホの小さなスピーカーでも当たりが分かるよう、上の倍音を足す。"""
    y = thump(dur, f0, f1, decay, width)
    t = t_axis(dur)[:len(y)]
    over = np.tanh(3.2 * y) - 0.9 * y
    skin = bandpass(RNG.standard_normal(len(y)), 220, 900) * np.exp(-t / (decay * 0.45)) * np.clip(t / width, 0, 1)
    return 0.62 * y + 0.9 * highpass(over, 180) + 0.30 * skin


def put(buf, x, time, gain):
    """最大振幅を gain に揃えて置く。"""
    return at(buf, x / (np.abs(x).max() + 1e-9), time, gain)


# 器の素材ごとの、いちばん低い鳴りの高さ。並びは HourglassFormData.rings_as と対。
VESSEL_BASE = {"iron": 620, "brass": 740, "glass": 1500, "stone": 340, "wood": 420, "cloth": 210}
# 上の砂の残り(割合)。SoundBank.play_vessel() の段と対。
VESSEL_LEVELS = (0.12, 0.45, 0.85)
IRON = [1, 1.51, 2.63, 3.9, 5.3]
STONE = [1, 1.83, 2.9, 4.4]


def vessel(kind, left, dur=0.9, hard=1.0):
    """器が鳴る。上に残った砂が多いほど低く詰まり、少ないほど高く細く伸びる。"""
    # 砂の量だけで高さが変わるよう、同じ素材は同じ叩き方で鳴らす。
    global RNG
    RNG = np.random.default_rng(zlib.crc32(kind.encode()))
    rise = 2 ** ((0.6 - left) * 0.9)
    f = VESSEL_BASE[kind] * rise
    ring = 0.55 + 0.9 * (1 - left)
    modes = {
        "glass": lambda: glass(f, 0.30 * ring),
        "brass": lambda: brass(f, 0.45 * ring),
        "wood": lambda: wood(f, 0.07 * ring),
        "iron": lambda: material(f, IRON, [1, .7, .45, .3, .2], 0.16 * ring, 0.6, 0.004, 1.2),
        "stone": lambda: material(f, STONE, [1, .5, .3, .12], 0.045 * ring, 0.9, 0.004),
        "cloth": lambda: material(f, [1, 1.6], [1, .3], 0.03 * ring, 1.0, 0.004),
    }[kind]()
    x = strike(dur, modes, 0.0004 / hard, 0.25 * hard, (2500, 9000))
    if kind != "glass":  # どの器にもガラスの胴がある
        x = layer(x, strike(dur, glass(1500 * rise, 0.16 * ring), 0.0004), -14)
    return x


def bowl(midi, dur, amp=1.0, soft=0.004):
    """日の音。鉢の縁を柔らかく打った、うなりのある長い響き。"""
    f = note(midi)
    x = np.zeros(n_of(dur))
    for r, a, d in [(1, 1, 1.0), (2.0, .22, .8), (2.71, .62, .6), (5.1, .27, .32), (8.2, .09, .18)]:
        for s in (-0.55, 0.55):
            g = f * r + s * r ** .5
            if g < SR * .45:
                x += strike(dur, [(g, a, d * dur * .42)], soft)
    return amp * highpass(x, f * .7, 3)


def bowls(notes, step, dur, amp=0.9, soft=0.003):
    x = np.zeros(n_of(dur + step * len(notes)))
    for i, midi in enumerate(notes):
        at(x, bowl(midi, dur, amp, soft), step * i)
    return x


def far(make):
    """奥の丘(相手)で起きた音。少しこもって遠い。"""
    return lambda: lowpass(make(), 3600, 1)


# ---- 画面 ----

def ui_hover():
    """指先が砂に触れた数粒。"""
    return drift(0.16, lambda t: np.sin(np.pi * np.clip(t / .14, 0, 1)) ** 2, .05, 2500, 12000)


def ui_press():
    """板を押す「こと」。足元の砂が少し鳴る。"""
    x = strike(.3, wood(270, .035), .0018) + .5 * strike(.3, wood(520, .016), .0009)
    return layer(lowpass(x, 4200), drift(.2, lambda t: np.exp(-t / .03), .3), -10, .02)


DEAL_TAP = 0.075


def deal():
    """マリガンの配り: 札が砂の上を滑って止まる。擦れの終わりに小さな「とっ」。"""
    slide = drift(.16, lambda t: np.sin(np.pi * np.clip(t / .15, 0, 1)) ** 2, .1, 2000, 10000)
    return layer(slide, strike(.08, wood(800, .012), .001), -4, DEAL_TAP)


def shift():
    """画面が替わる。砂丘が動く低い風と砂。"""
    d = 0.42
    env = lambda t: np.sin(np.pi * np.clip(t / d, 0, 1)) ** 2
    wind = bandpass(RNG.standard_normal(n_of(d)), 120, 480) * env(t_axis(d))
    return layer(drift(d, env, .5, 200, 7000), wind, -1)


# ---- 場に出す ----
# 並びは CardUnitFx.Weight(軽い・中・重い)と対。立ち上がる秒は CardUnitFx の *_LAND_DURATION と同じ。
WEIGHTS = (0.0, 0.4, 1.0)
RISE_SECONDS = (0.24, 0.30, 0.36)


def card_melt():
    """札が砂へ倒れてほどける「ぱさっ」。"""
    x = drift(.45, lambda t: np.clip(t / .008, 0, 1) * np.exp(-t / .085), .55)
    return layer(x, boom(.25, 150, 85, .035, .003), -5)


def rise(step):
    """砂を割って器が立ち上がる「ずずっ」。据わる音は place() が受け持つ。"""
    d = RISE_SECONDS[step]
    env = lambda t: ease(t, 0, .10) * (1 - ease(t, d - .04, d + .08)) * (.5 + .5 * t / d)
    return lambda: drift(d + .1, env, .35 + .5 * WEIGHTS[step], 250, 9000)


def place(step=1):
    """器が砂へ据わる。器の鳴り(vessel)は、鳴らす側が素材に合わせて重ねる。"""
    w = WEIGHTS[step]
    x = boom(.7, 130 - 45 * w, 78 - 34 * w, .05 + .13 * w, .002)
    return layer(x, splash(.5, .05 + .09 * w, .5 + .4 * w), -3 + 2 * w)


def settle():
    """攻撃から戻った駒が、元のくぼみに収まる。"""
    return layer(boom(.2, 170, 100, .03, .003), splash(.2, .03, .2), -6)


# ---- 攻撃と効果 ----
# 当たるまでの秒は CardViewStrike の PULL + DASH、詰めた割合は QUICK_SCALE と同じ。
RUN_SECONDS = 0.27
QUICK_RATE = 0.6


def run(rate=1.0):
    """構えてから、砂を滑って当たるまで。"""
    hit = RUN_SECONDS * rate
    env = lambda t: ease(t / rate, .10, RUN_SECONDS) ** 1.3 + .25 * ease(t / rate, 0, .06) * (1 - ease(t / rate, .08, .13))
    return lambda: drift(hit + .02, env, .6, 250, 8000)


def clash():
    """砂時計どうしが当たる。どちらの器かは vessel が鳴らし分ける。"""
    return layer(boom(.4, 220, 95, .05, .0015), splash(.5, .07, .7), -2)


def damage(heavy=False):
    """本体(砂丘)への一撃。大きいほど山が低く崩れる。"""
    size = 1.0 if heavy else 0.55
    x = boom(1.0, 105, 41 + 14 * (1 - size), .10 + .09 * size, .0015)
    x = layer(x, drift(.9, lambda t: np.clip(t / .004, 0, 1) * np.exp(-t / (.10 + .12 * size)), size), -3)
    return layer(x, strike(.6, wood(160, .09), .004, .3, (400, 2500)), -4)


def throw():
    """影が砂になって飛ぶ。"""
    return drift(.24, lambda t: ease(t, 0, .17) * (1 - ease(t, .17, .24)), .25, 500, 9000)


def hurt(count):
    """効果のダメージ。当たったしぶきの後に、砕けた砂が count 粒こぼれる。"""
    def make():
        x = np.zeros(n_of(.8))
        body = layer(splash(.6, .07, .85), boom(.5, 170, 62, .055 + .006 * count, .0015), -1)
        put(x, body, 0, .9)
        return put(x, grains(.6, count, 1800, 3600, .05, .055), 0, .32)
    return make


CRUMBLE_POP = 0.03
CRUMBLE_CARRY = 0.56


def unit_break():
    """器が上から砂に崩れる。ガラスが先に「ぴきっ」、続いて全部が砂になって落ち、墓地へ流れる。"""
    x = np.zeros(n_of(1.5))
    pop = strike(.35, glass(2300, .05), .0001, 1.0, (2500, 12000)) + .55 * pad(shards(.35, 12, 2600, 8000, .05), .35)
    put(x, pop, 0, .42)
    env = lambda t: ease(t, 0, .10) * np.exp(-np.clip(t - .36, 0, None) / .10) * (.6 + .5 * t / .4)
    put(x, layer(drift(.95, env, .95), boom(.6, 95, 48, .16, .03), -4, .10), CRUMBLE_POP, .85)
    return put(x, drift(.70, lambda t: ease(t, 0, .2) * (1 - ease(t, .3, .7)), .12, 1500, 12000), CRUMBLE_CARRY, .22)


def glass_break():
    """硝子の膜だけが割れる。砂を持たない、高く軽い音。"""
    x = strike(.6, glass(2700, .09), .0001, 1.2, (3000, 13000))
    return layer(x, shards(.6, 22, 2800, 9500, .11), -1, .004)


def recall():
    """器が砂の筋になって手札へ戻る。"""
    return drift(.62, lambda t: ease(t, 0, .22) * (1 - ease(t, .28, .6)) * (.6 + .6 * t), .25, 900, 11000)


def poison_melt():
    """毒砂で溶ける「じゅわっ」。膨らんでしぼむ泡立ちと、低く沈んでいく音。硝子の破片は持たない。"""
    d = 1.1
    t = t_axis(d)
    swell = np.clip(t / 0.1, 0, 1) * np.exp(-t / 0.3)
    fizz = bandpass(RNG.standard_normal(len(t)), 900, 5000) * swell
    pops = bubbles(d, 55, 350, 1600, 0.2)
    sink = thump(d, 230, 70, 0.22, width=0.02)
    return lowpass(0.18 * fizz + 0.6 * pops + 0.6 * sink, 7000)

FLIP_SECONDS = 0.42


def flip():
    """ガラスだけが回り、中の砂がなだれる。回りきった器の鳴りは、鳴らす側が新しい砂の量で重ねる。"""
    x = np.zeros(n_of(1.0))
    d = FLIP_SECONDS
    put(x, bandpass(RNG.standard_normal(n_of(d)), 500, 2600) * np.sin(np.pi * t_axis(d) / d) ** 2, 0, .16)
    put(x, strike(.15, brass(1900, .02), .0002, .5, (3000, 9000)), .02, .18)
    slide = drift(.75, lambda t: ease(t, .02, .22) * np.exp(-np.clip(t - .24, 0, None) / .11), .42, 700, 12000)
    return put(x, slide, .10, .62)


# 砂術の模様。刻む秒と回る秒は SpellImprint の CARVE_SECONDS・WHIRL_SECONDS と同じ。
CARVE_SECONDS = 0.36
WHIRL_SECONDS = 0.20


def reveal():
    """相手の札が表へ返る。"""
    return layer(ui_hover(), strike(.2, wood(900, .012), .0008), -3, .10)


def spell(light=False):
    """模様が砂に刻まれ、回り出して嵐になる。軽い砂術は、動く砂を減らす。"""
    hit = CARVE_SECONDS + WHIRL_SECONDS
    x = np.zeros(n_of(1.6))
    etch = drift(.46, lambda t: ease(t, 0, .08) * (1 - ease(t, .32, .46)) * (.7 + .3 * np.sin(2 * np.pi * 9 * t)), .3, 1200, 11000)
    put(x, etch, 0, .34)
    d = 1.1
    swell = lambda t: ease(t, 0, .24) * np.exp(-np.clip(t - .28, 0, None) / .20)
    storm = drift(d, lambda t: swell(t) * (1 + .3 * np.sin(2 * np.pi * (3 + 5 * t) * t)), .35 if light else 1.0)
    wind = bandpass(RNG.standard_normal(n_of(d)), 160, 620) * swell(t_axis(d))
    return put(x, layer(storm, wind, -8 if light else -2), hit - .26, .7 if light else .95)


# ---- 手番 ----

def turn_end():
    """自分の番が終わり、日が相手の丘へ移る。鉢がひとつ低く鳴る。"""
    return bowl(62, 1.8, 1.0, .010)


def turn_start():
    """自分の番。鉢が2つ、上へ向けて鳴る。"""
    return layer(bowl(67, 2.2, 1.0, .006), bowl(74, 2.0, 1.0, .004), -4, .11)


# マナの粒が満ちる音。何粒目かで高さが決まる(MatchState.MAX_MANA まで)。
MANA_STEPS = (0, 2, 4, 7, 9, 12, 14)


def mana(i):
    return lambda: strike(.4, glass(1980 * 2 ** (MANA_STEPS[i] / 12), .11), .0004)


# ---- 始まりと決着 ----
# CardMatchOpening の STAND_DELAY・FOE_STAND_DELAY・STAND_SECONDS と同じ。
STAND_AT = (0.20, 0.38)
STAND_LAND = 0.24


def match_start():
    """2つの器が砂から立ち、向き合う。2つ目が立ちきるところで低い一打。"""
    x = np.zeros(n_of(2.8))
    for i, start in enumerate(STAND_AT):
        put(x, rise(1)(), start, .30)
        put(x, place(1 + i), start + STAND_LAND, .55 + .15 * i)
    toll = layer(bowl(55, 2.1, 1.0, .003), boom(.9, 80, 36, .24, .002), -1)
    return put(x, toll, STAND_AT[1] + STAND_LAND, .62)


BOARD_RISE = 0.5


def board_open():
    """砂丘がせり上がって盤面になり、板が据わる。"""
    x = np.zeros(n_of(2.4))
    env = lambda t: ease(t, 0, .3) * (1 - ease(t, BOARD_RISE - .05, BOARD_RISE + .15))
    put(x, drift(BOARD_RISE + .2, env, .9, 150, 6000), 0, .34)
    seat = layer(boom(1.0, 100, 38, .22, .002), strike(.8, wood(120, .10), .004), -3)
    seat = layer(seat, bowl(60, 1.8, 1.0, .003), -6)
    return put(x, layer(seat, splash(.7, .14, .9), -5), BOARD_RISE, .85)


def turn_order():
    """マリガン前の先手・後手。鉢をひとつ、柔らかく。"""
    return bowl(69, 1.4, .8, .008)


# SandGroove の BREAK_SECONDS・SPLIT_AT と同じ。
GROOVE_BREAK = 0.8
GROOVE_SPLIT = 0.32


def vessel_shatter():
    """体力の溝が割れる。ひびが走り、2つに割れて砂がこぼれ落ちる。"""
    x = np.zeros(n_of(1.9))
    for i, start in enumerate((0.0, 0.10, 0.17, 0.24)):
        crack = strike(.2, material(520 + 90 * i, STONE, [1, .5, .3, .12], .03, .9, .004), .0002, 1.2, (1500, 8000))
        put(x, crack, start, .20 + .07 * i)
    burst = layer(boom(1.0, 100, 40, .20, .0015), strike(.6, wood(190, .06), .0006, 1.0, (900, 6000)), -3)
    burst = layer(burst, .8 * shards(.8, 26, 1500, 6500, .14), -6, .004)
    put(x, burst, GROOVE_SPLIT, .9)
    fall = drift(1.3, lambda t: ease(t, 0, .06) * (1 - .55 * ease(t, .1, .45)) * (1 - ease(t, .4, 1.25)), 1.0)
    return put(x, fall, GROOVE_SPLIT + .02, .55)


# ResultScene の TEXT_DELAY と同じ。
RESULT_TEXT_AT = 0.40


def result_win():
    """日が昇る。砂が舞い上がり、勝敗の字が出るところで日の和音が開く。"""
    x = np.zeros(n_of(3.6))
    put(x, drift(.60, lambda t: ease(t, 0, .3) * (1 - ease(t, .35, .60)), .4, 600, 11000), .04, .32)
    chord = layer(bowls([62, 67, 71, 74, 79, 83], .055, 2.9), boom(.9, 90, 44, .2, .003), -4)
    return put(x, chord, RESULT_TEXT_AT, .85)


def result_lose():
    """日が沈む。低い鉢が2つ、間を置いて鳴り、器の砂が落ちきる。"""
    x = np.zeros(n_of(3.6))
    at(x, bowl(69, 2.2, .8, .006), RESULT_TEXT_AT)
    at(x, bowl(62, 2.6, 1.0, .008), RESULT_TEXT_AT + .52)
    return layer(x, drift(1.3, lambda t: ease(t, 0, .4) * (1 - ease(t, .5, 1.3)), .1, 1500, 9000), -16, .3)


# RankPromotion の FILL_SECONDS と同じ。
RANK_FILL_SECONDS = 0.70


def star():
    """★が1つ灯る。小さな硝子と、ひとつかみの砂。"""
    x = strike(.7, glass(1760, .16), .0004)
    return layer(x, grains(.3, 6, 2600, 5200, .01, .03), -16)


def rank_fill():
    """日の中へ砂が溜まっていく。溜まるほど高く、速くなる。"""
    dur = RANK_FILL_SECONDS
    x = np.zeros(n_of(dur + .2))
    env = lambda t: (.3 + .7 * ease(t, 0, dur * .9)) * (1 - ease(t, dur - .06, dur + .05))
    put(x, drift(dur + .1, env, .5, 400, 9000), 0, .5)
    for i, midi in enumerate((62, 67, 69, 74)):
        put(x, bowl(midi, .8, 1.0, .010), dur * i / 4, .16 + .05 * i)
    return x


def rank_up():
    """徽章が替わる。金属を1つ打ち、日の和音が開く。"""
    x = np.zeros(n_of(3.0))
    hit = layer(strike(1.0, brass(990, .40), .0004, .3), boom(.8, 96, 46, .18, .002), -5)
    put(x, hit, 0, .55)
    put(x, bowls([67, 71, 74, 79], .05, 2.4), .02, .8)
    return x


# PackDig の LOOSEN_SECONDS と同じ。
SEAL_SECONDS = 0.26


def pack_open():
    """封蝋が割れて紐が解け、器の底が抜けて、砂が一度にあふれる。"""
    x = np.zeros(n_of(1.6))
    crack = strike(.2, material(760, STONE, [1, .5, .3, .12], .025, .9, .004), .0002, 1.0, (1800, 8000))
    put(x, crack, 0, .42)
    put(x, .8 * shards(.4, 10, 1200, 4200, .07), .02, .22)
    put(x, layer(boom(.6, 150, 62, .09, .002), strike(.3, glass(1250, .10), .0005), -9), SEAL_SECONDS, .8)
    pour = drift(1.2, lambda t: ease(t, 0, .05) * (1 - ease(t, .25, 1.15)), 1.0)
    return put(x, pour, SEAL_SECONDS + .02, .7)


# DigLegend の GATHER_SECONDS と同じ。
LEGEND_GATHER = 0.85


def legend_rise():
    """山の砂が逆さに空へ昇る。粒がだんだん細かく速くなり、集まりきったところで途切れる。"""
    d = LEGEND_GATHER
    low = drift(d, lambda t: ease(t, 0, .25) * (1 - ease(t, d * .5, d)), .9, 200, 4000)
    high = drift(d, lambda t: ease(t, .1, d * .95) ** 1.6, .3, 1800, 12000)
    x = layer(low, high, 0)
    return layer(x, bowl(55, d + .2, .8, .06), -12, .05)


def legend():
    """砂が一度に落ち、日の和音が高く開く。勝利の音より短く、明るい。"""
    x = np.zeros(n_of(3.0))
    put(x, layer(boom(1.0, 110, 42, .18, .002), splash(.8, .14, 1.0), -2), 0, .7)
    return put(x, bowls([67, 74, 78, 81, 86, 90], .045, 2.5, .9, .002), .04, .85)


def coins():
    """砂金が数えられる。"""
    count = 8
    x = np.zeros(n_of(.9))
    for i in range(count):
        coin = strike(.25, brass(note(96 + (i % 3) * 2), .05), .0003, .3, (4000, 11000))
        at(x, coin, .055 * i, .6 + .4 * i / count)
    return layer(x, drift(.5, lambda t: np.sin(np.pi * np.clip(t / .46, 0, 1)), .1, 2500, 12000), -4)


# ---- カードごとの音が使う、音程のある鳴り物 ----

def note(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def hand_bell(midi, dur, amp=1.0):
    """真鍮の小鈴。鈴らしい短3度(tierce)の部分音と、ゆっくりしたうなりを持つ。"""
    return amp * strike(dur, brass(note(midi) / 2.0, 1.6), 0.0004)


def music_box(midi, dur, amp=1.0):
    """オルゴールの櫛歯。弾く爪の小さな当たりと、片持ち梁の高い倍音が早く消える響き。"""
    f = note(midi)
    modes = material(f, TINE, [1.0, 0.22, 0.05], 1.5 * (440 / f) ** 0.3, 1.0, detune=0.0, pair_hz=0.5)
    return amp * strike(dur, modes, 0.0002, 0.15, (5000, 12000))


def sequence(voice, seq, dur):
    x = np.zeros(n_of(dur))
    for start, midi, amp, length in seq:
        at(x, voice(midi, length, amp), start)
    return x


CHRONOS_LAND_AT = 0.38
## 歯車の輪が回りきって噛み合う位置(秒)。`chronos_entrance.gd` の SPIN の終わりに合わせる。
CHRONOS_LOCK_AT = 0.98


def sig_chronos():
    """クロノスの登場。高くから重く落ちる「どしん」、真鍮の歯車が回る「かたかた」、噛み合って止まる「がちん」。"""
    d = 1.6
    x = np.zeros(n_of(d))
    at(x, thump(0.9, 90, 38, 0.25, width=0.002), CHRONOS_LAND_AT, 1.3)
    at(x, strike(0.6, wood(150, 0.12), 0.004), CHRONOS_LAND_AT, 0.8)
    at(x, strike(0.6, glass(1900, 0.2), 0.0005), CHRONOS_LAND_AT, 0.25)
    dust = sand(0.4, 2500, 1500, 7000, lambda t: np.exp(-t / 0.1))
    at(x, dust, CHRONOS_LAND_AT + 0.01, 0.4)
    ticks = 9
    for i in range(ticks):
        time = CHRONOS_LAND_AT + 0.1 + (CHRONOS_LOCK_AT - CHRONOS_LAND_AT - 0.14) * i / (ticks - 1)
        at(x, strike(0.08, brass(2300 + 40 * (i % 2), 0.02), 0.0002, 0.5, (3000, 9000)), time, 0.22)
    at(x, strike(0.7, brass(420, 0.3), 0.0004, 0.6, (2000, 8000)), CHRONOS_LOCK_AT, 0.9)
    at(x, thump(0.3, 180, 110, 0.05), CHRONOS_LOCK_AT, 0.4)
    x = layer(x, rec("impactWood_heavy_000.ogg"), -4, CHRONOS_LAND_AT)
    x = layer(x, rec("impactMetal_heavy_001.ogg"), -6, CHRONOS_LOCK_AT)
    return lowpass(x, 11000)


## 鐘が鳴る位置(秒)。`clocktower_effect.gd` の鐘の振りの頂点に合わせる。
CLOCKTOWER_TOLL_AT = 0.16


def sig_clocktower():
    """クロックタワーの鐘「ごーん」。低い青銅の鐘が長く唸り、波紋の間ずっと響く。"""
    d = 2.4
    x = np.zeros(n_of(d))
    bell = strike(d, brass(note(45), 1.4), 0.0008, 0.3, (1500, 6000))
    hum = strike(d, brass(note(33), 2.0), 0.002)
    at(x, bell + 0.5 * hum, CLOCKTOWER_TOLL_AT)
    return lowpass(x, 8000)


# ---- 登場の演出の音(打点は各 `*_entrance.gd` の定数に合わせる) ----
# 登場の音は置く音の代わりに鳴る(card_match_sound.gd)ため、どれも着地に置く音を持ち、その上へ
# カードごとの動きの音を重ねる。重ねる音の大きさは着地の音からの dB で書く。

## 駒が台座へ落ちきる位置(秒)。`CardUnitFx.LAND_DURATION` / `HEAVY_LAND_DURATION`。
LAND_AT = 0.26
HEAVY_LAND_AT = CHRONOS_LAND_AT
## 風切りの録音(13本入り)の各1本の頭(秒)。
WHOOSH_STARTS = [0.22, 1.27, 2.27, 3.42]


def pitch(x, ratio):
    """高さを ratio 倍にする(長さは 1/ratio 倍になる)。"""
    if ratio == 1.0:
        return x
    return signal.resample_poly(x, 100, int(round(100 * ratio)))


def whoosh(i=0, ratio=1.0):
    """短い風切り。"""
    return pitch(rec("fs427979_Kinoton.mp3", WHOOSH_STARTS[i], 0.45, fade_out=0.15), ratio)


def grind(ratio=1.0):
    """石が擦れてせり上がる「ごり」。"""
    return pitch(rec("fs743262_qubodup.mp3", 0.0, 0.39, fade_in=0.03, fade_out=0.1), ratio)


def tink(f, decay=0.4, dur=1.0):
    """硝子の小さな「ちん」。"""
    return strike(dur, glass(f, decay), 0.0002)


def chime(freqs, step, decay=0.35):
    """硝子の粒を step 秒おきに順に鳴らす(きらめき・光が走る)。"""
    x = np.zeros(n_of(step * len(freqs) + 1.0))
    for i, f in enumerate(freqs):
        at(x, tink(f, decay), step * i, 1.0 - 0.4 * i / max(1, len(freqs) - 1))
    return x


def landing(d, heavy=False):
    """登場の土台:着地の位置に置く音。重い登場は、木の重い当たりと低い地鳴りを足す。"""
    x = np.zeros(n_of(d))
    t = HEAVY_LAND_AT if heavy else LAND_AT
    at(x, place(), t)
    if heavy:
        x = layer(x, rec("impactWood_heavy_000.ogg"), -2, t)
        x = layer(x, thump(0.9, 90, 38, 0.25, width=0.002), -1, t)
    return x


def sig_freeze():
    """フリーズ:氷が駒を這い上がる「ぴしぴし」、頭の上で結晶がきらめく。"""
    climb = 0.28
    x = landing(1.3)
    x = layer(x, rec("fs206156_ahill86.mp3", 0.25, climb + 0.05, fade_out=0.06), -5, LAND_AT + 0.01)
    return layer(x, chime([3300, 4400, 5200], 0.06, 0.5), -7, LAND_AT + climb)


def sig_relic():
    """レリック:石の箱がせり上がり、蓋がきしんで開き、光の粒が抜けていく。"""
    rise, lid = 0.24, 0.2
    x = landing(1.4)
    x = layer(x, grind(1.1), -6, LAND_AT)
    x = layer(x, rec("creak3.ogg", 0.0, 0.34), -9, LAND_AT + rise - 0.06)
    mote = sequence(music_box, [(0.0, 84, .7, 1.0), (0.07, 88, .6, 1.0), (0.14, 91, .5, 1.2)], 1.4)
    return layer(x, mote, -11, LAND_AT + rise + lid)


def sig_middle():
    """ミドル:台座の縁に紫の粒が5つ灯り、渦を巻いて吸い込まれ、駒が一度低く脈打つ。"""
    light, swirl = 0.22, 0.42
    x = landing(1.5)
    x = layer(x, chime([2400, 2700, 3000, 3300, 3600], light / 5, 0.25), -12, LAND_AT)
    x = layer(x, whoosh(1, 0.7), -10, LAND_AT + light)
    pulse = thump(0.5, 140, 70, 0.12, width=0.01) + 0.3 * pad(bubbles(0.5, 12, 300, 900, 0.05), 0.5)
    return layer(x, pulse, -5, LAND_AT + light + swirl)


def sig_phase():
    """フェイズ:左右から刃が2枚走り、頭上で×に交差して「しゃきん」と閃く。"""
    slash = 0.3
    x = landing(1.2)
    x = layer(x, rec("drawKnife1.ogg"), -7, LAND_AT)
    x = layer(x, rec("drawKnife2.ogg"), -8, LAND_AT + 0.05)
    flash = strike(0.8, brass(2400, 0.4), 0.0002, 0.6, (4000, 11000))
    return layer(x, flash, -5, LAND_AT + slash)


def sig_grain():
    """グレイン:砂粒が3粒ぽつぽつと落ち、台座で小さく跳ねる。"""
    gap, fall = 0.14, 0.2
    x = landing(1.2)
    for i in range(3):
        puff = sand(0.12, 900, 2500, 8000, lambda t: np.exp(-t / 0.03))
        tick = strike(0.2, wood(2200 + 250 * i, 0.02), 0.0003) + 0.4 * pad(puff, 0.2)
        x = layer(x, tick, -9, LAND_AT + gap * i + fall)
    return x


# `dash_entrance.gd` の RUN と、`shield_entrance.gd` の RISE・HOLD・CRUMBLE。
DASH_RUN = 0.22
SHIELD_RISE = 0.24
SHIELD_HOLD = 0.24
SHIELD_CRUMBLE = 0.30


def stand(kind, step, left):
    """器が砂へ据わる音と、その器の鳴り。登場の音は据わる音の代わりに鳴るため、必ず含める。"""
    return layer(place(step), vessel(kind, left), -7)


def sig_dash():
    """ダッシュ:砂を蹴って走り込み、くぼみで急に止まって、砂が前へ飛ぶ。"""
    x = np.zeros(n_of(1.1))
    run_in = drift(DASH_RUN + .03, lambda t: ease(t, 0, DASH_RUN) ** 1.3 * (1 - ease(t, DASH_RUN, DASH_RUN + .03)), .55, 300, 9000)
    put(x, run_in, 0, .55)
    put(x, stand("cloth", 0, .5), DASH_RUN, .80)
    brake = drift(.45, lambda t: np.clip(t / .006, 0, 1) * np.exp(-t / .10), .60, 500, 11000)
    return put(x, brake, DASH_RUN, .60)


def sig_shield():
    """シールド:砂が盛り上がって盾が突き立ち、ひと呼吸おいて砂に崩れる。"""
    x = np.zeros(n_of(1.4))
    up = drift(SHIELD_RISE + .06, lambda t: ease(t, 0, .07) * (1 - ease(t, SHIELD_RISE - .02, SHIELD_RISE + .06)) * (.5 + 2 * t), .80, 220, 7000)
    put(x, up, 0, .50)
    put(x, layer(stand("iron", 1, .85), boom(.6, 105, 48, .11, .002), -3), SHIELD_RISE, .85)
    fall = drift(.62, lambda t: ease(t, 0, .12) * (1 - ease(t, SHIELD_CRUMBLE - .06, .60)), .45, 500, 10000)
    return put(x, fall, SHIELD_RISE + SHIELD_HOLD, .26)


def sig_sand():
    """サンド:着地と同時に砂の波紋が広がり、縁から砂がさらさらとこぼれる。"""
    spill = 0.4
    x = landing(1.1)
    flow = rec("fs825859_Vrymaa.mp3", 5.0, spill + 0.1, fade_in=0.02, fade_out=0.15)
    return layer(x, flow, -3, LAND_AT + 0.01)


def sig_watcher():
    """ワッチャー:目の紋が低い響きとともに開き、左右を見渡してから閉じる。"""
    opening, look = 0.2, 0.44
    x = landing(1.6)
    x = layer(x, strike(1.2, brass(note(50), 1.0), 0.003), -8, LAND_AT)
    x = layer(x, whoosh(0, 0.6), -13, LAND_AT + opening)
    x = layer(x, whoosh(1, 0.6), -13, LAND_AT + opening + look / 2)
    return layer(x, strike(0.2, wood(900, 0.03), 0.002), -12, LAND_AT + opening + look)


def sig_glass():
    """グラス:駒の表面を光の筋が走り、肩で星が「きらん」と瞬く。"""
    sweep = 0.3
    x = landing(1.3)
    x = layer(x, chime([2600, 3100, 3700, 4400], sweep / 4, 0.2), -10, LAND_AT)
    return layer(x, tink(5200, 0.6), -3, LAND_AT + sweep)


def sig_vamp():
    """ヴァンプ:コウモリが2匹、羽ばたきながら左右へ飛び去る。"""
    fly, flaps, lag = 0.62, 4, 0.08
    x = landing(1.3)
    flap = rec("cloth4.ogg", 0.04, 0.12, fade_out=0.04)
    for bat in range(2):
        for k in range(flaps):
            x = layer(x, flap, -6 - 2.5 * k - 2 * bat, LAND_AT + lag * bat + fly / flaps * k)
    return x


def sig_drill():
    """ドリル:錐が唸りを上げて回り、真下へ突き下ろされて石くずが散る。"""
    hover, plunge = 0.14, 0.18
    x = landing(1.4)
    d = hover + plunge
    t = t_axis(d)
    f = 180 + 520 * (t / d) ** 2
    buzz = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR)
    whir = buzz * (0.6 + 0.4 * np.sin(2 * np.pi * 38 * t)) * np.clip(t / 0.04, 0, 1)
    x = layer(x, bandpass(whir, 300, 3000), -10, LAND_AT)
    return layer(x, rec("impactMining_000.ogg", 0.0, 0.7), -2, LAND_AT + d)


def sig_lance():
    """ランス:長い槍が一直線に突き抜ける「ひゅっ」と、穂先の金属の擦れ。"""
    x = landing(1.0)
    x = layer(x, whoosh(3, 1.25), 0, LAND_AT - 0.03)
    return layer(x, rec("drawKnife3.ogg", 0.05, 0.4), -9, LAND_AT + 0.02)


def sig_twin():
    """ツイン:左右に同じ音の残像が2つ鳴り、寄り合って1つに重なる。"""
    split, merge = 0.16, 0.36
    f = note(84)
    x = landing(1.4)
    x = layer(x, tink(f, 0.3) + tink(f * 1.03, 0.3), -9, LAND_AT)
    x = layer(x, whoosh(2, 1.4), -13, LAND_AT + split)
    return layer(x, tink(f, 0.8) + tink(f * 1.002, 0.8), -5, LAND_AT + split + merge)


def sig_lock():
    """ロック:南京錠が現れ、掛け金が「かちり」と閉まる。"""
    appear, snap = 0.14, 0.1
    x = landing(1.1)
    x = layer(x, strike(0.3, brass(2600, 0.06), 0.0002), -12, LAND_AT)
    x = layer(x, rec("metalLatch.ogg", 0.025, 0.2), 0, LAND_AT + appear + snap - 0.01)
    return layer(x, tink(4200, 0.4), -12, LAND_AT + appear + snap + 0.03)


def sig_gate():
    """ゲート:石の門柱がせり上がり、横木が「ごとん」と渡って、また沈む。"""
    rise, lintel, hold = 0.22, 0.12, 0.16
    x = landing(1.5)
    x = layer(x, grind(1.0), -5, LAND_AT)
    x = layer(x, rec("impactMining_000.ogg", 0.0, 0.5), -4, LAND_AT + rise + lintel)
    return layer(x, grind(0.8), -9, LAND_AT + rise + lintel + hold)


def sig_poison():
    """ポイズン:紫の泡が3つぶくぶくと立ちのぼり、順にはじける。"""
    rise, lag = 0.34, 0.1
    x = landing(1.3)
    x = layer(x, bubbles(0.6, 30, 250, 900, 0.2), -7, LAND_AT)
    for i in range(3):
        pop = bubbles(0.15, 4, 700 + 200 * i, 1500 + 200 * i, 0.01) + 0.4 * pad(scrape(0.03, 2000, 7000), 0.15)
        x = layer(x, pop, -7, LAND_AT + lag * i + rise)
    return x


def sig_guard():
    """ガード:大きな盾が降りて卓に「どすん」と突き立ち、縁がきらりと光る。"""
    drop = 0.2
    x = landing(1.3)
    x = layer(x, whoosh(1, 0.9), -8, LAND_AT - 0.04)
    x = layer(x, rec("impactMetal_heavy_001.ogg"), 0, LAND_AT + drop)
    x = layer(x, rec("impactWood_heavy_000.ogg"), -4, LAND_AT + drop)
    return layer(x, tink(3000, 0.5), -13, LAND_AT + drop + 0.08)


def sig_mirror():
    """ミラー:鏡が立ち、鏡面を光がよぎって、反射光が高く「きん」と跳ね返る。"""
    appear, sweep = 0.14, 0.22
    x = landing(1.4)
    x = layer(x, tink(2000, 0.3), -11, LAND_AT)
    x = layer(x, chime([3000, 3500, 4000], sweep / 3, 0.2), -11, LAND_AT + appear)
    x = layer(x, tink(4800, 0.6), -3, LAND_AT + appear + sweep)
    return layer(x, tink(4800 * 1.5, 0.4), -12, LAND_AT + appear + sweep + 0.08)


def sig_wall():
    """ウォール:重く落ちて、足元の石畳に「ばりばり」とひびが走る。"""
    crack = 0.3
    x = landing(1.3, heavy=True)
    cracks = np.zeros(n_of(crack + 0.2))
    for _ in range(14):
        piece = strike(0.1, wood(RNG.uniform(900, 1700), 0.012), 0.0001, 0.8, (2000, 7000))
        at(cracks, piece, crack * RNG.uniform(0.0, 1.0) ** 1.4, RNG.uniform(0.4, 1.0))
    x = layer(x, cracks, -6, HEAVY_LAND_AT + 0.02)
    return layer(x, grind(0.7), -12, HEAVY_LAND_AT + 0.02)


def sig_bypass():
    """抜け道:光る小道がうねりながら伸びていく上り音階と、先に灯る矢じりの「ちん」。"""
    grow = 0.42
    x = landing(1.4)
    steps = [72, 74, 76, 79, 81, 84]
    run = sequence(music_box, [(grow / len(steps) * i, m, .6, 0.8) for i, m in enumerate(steps)], 1.3)
    x = layer(x, run, -11, LAND_AT)
    return layer(x, tink(3600, 0.5), -5, LAND_AT + grow)


def sig_colossus():
    """コロッサス:重く落ちて地響きが2度うねり、砕けた石の欠片が跳ねる。"""
    quake = 0.5
    x = landing(1.5, heavy=True)
    x = layer(x, thump(1.0, 70, 32, 0.35, width=0.01), -7, HEAVY_LAND_AT + 0.02)
    x = layer(x, thump(0.8, 60, 30, 0.3, width=0.02), -10, HEAVY_LAND_AT + quake * 0.2)
    chips = np.zeros(n_of(quake + 0.3))
    for _ in range(10):
        piece = strike(0.1, wood(RNG.uniform(1500, 2600), 0.015), 0.0002)
        at(chips, piece, RNG.uniform(0.05, quake), RNG.uniform(0.3, 1.0))
    return layer(x, chips, -9, HEAVY_LAND_AT)


# ---- コスト6以上の効果の演出の音(結果の音は進行役が着弾で鳴らすため、届くまでだけを鳴らす) ----

def sig_obelisk():
    """オベリスク:石の尖塔がせり上がり、先端から光線が「きゅん」と放たれる。"""
    rise = 0.22
    x = pad(grind(1.0), 1.2)
    beam = layer(whoosh(0, 1.6), chime([3500, 4200, 5000], 0.04, 0.2), -6)
    return layer(x, beam, 0, rise)


def sig_tower():
    """タワー:投石機の腕がきしんで振り上がり、「がこん」と石を放って、石が風を切って飛ぶ。"""
    appear, fling = 0.12, 0.14
    x = pad(rec("creak1.ogg", 0.12, 0.3), 1.2)
    x = layer(x, pitch(rec("impactWood_heavy_000.ogg"), 1.4), 2, appear + fling)
    return layer(x, whoosh(2, 0.7), -4, appear + fling + 0.02)


def sig_anchor():
    """アンカー:錨が鎖を鳴らして沈み、「がん」と食い込んで、金色の響きが味方へ広がる。"""
    sink = 0.26
    x = pad(rec("fs637356_kyles.mp3", 0.55, sink + 0.05, fade_out=0.05), 1.4)
    x = layer(x, rec("impactMetal_heavy_001.ogg"), 3, sink)
    x = layer(x, thump(0.5, 110, 55, 0.12), 0, sink)
    return layer(x, hand_bell(74, 1.0, 1.0), -4, sink + 0.04)


def sig_sage():
    """セージ:帽子が布の柔らかさでふわりと載り、札から抜けた玉が高く「ちん」と昇る。"""
    settle = 0.4
    x = landing(1.3)
    hat = lowpass(rec("cloth4.ogg", 0.04, 0.2, fade_in=0.04, fade_out=0.08), 2500)
    x = layer(x, hat, -8, LAND_AT + 0.08)
    x = layer(x, whoosh(3, 1.1), -14, LAND_AT + 0.02)
    x = layer(x, chime([3000, 3600], 0.05, 0.3), -9, LAND_AT + settle + 0.04)
    return layer(x, tink(4800, 0.5), -5, LAND_AT + settle + 0.12)


def sig_grimoire():
    """グリモア:厚い紙が続けてめくれ、低い声のうなりが重なっていき、重い打点で落ちる。"""
    flips, open_at, read, gather, fall = 4, 0.2, 0.5, 0.1, 0.15
    hit = open_at + read + gather + fall
    x = np.zeros(n_of(hit + 0.5))
    for i in range(flips):
        page = scrape(0.1, 2500, 9000) + 0.6 * lowpass(rec("cloth4.ogg", 0.05, 0.1, fade_out=0.05), 4000)
        x = layer(x, page, -3 - 1.5 * (i % 2), open_at + read / flips * i)
    t = t_axis(gather + fall + 0.1)
    swell = np.sin(np.clip(t / (gather + fall), 0, 1) * np.pi / 2) ** 2
    hum = sum(np.sin(2 * np.pi * f * t + k) for k, f in enumerate([98, 98.7, 147, 196, 197.2]))
    x = layer(x, lowpass(hum, 600) * swell, -9, open_at + read)
    x = layer(x, thump(1.0, 95, 40, 0.3, width=0.004), -1, hit)
    return layer(x, rec("impactWood_heavy_000.ogg"), -5, hit)


def sig_maestro():
    """マエストロ:指揮棒が空を切って振り下ろされ、打点で明るい和音がきらめいて広がる。"""
    swing = 0.3
    x = landing(1.2)
    x = layer(x, whoosh(2, 1.2), -12, LAND_AT + 0.06)
    x = layer(x, chime([1047, 1319, 1568, 2093], 0.035, 0.5), -8, LAND_AT + swing)
    return layer(x, tink(4200, 0.4), -10, LAND_AT + swing + 0.02)


def sig_zero_hour():
    """ゼロアワー:時計の秒針が速まりながら刻み、針が重なる打点で低い鐘と澄んだ和音が重なって鳴る。"""
    appear, turn = 0.18, 0.62
    hit = appear + turn
    x = np.zeros(n_of(hit + 1.6))
    for i in range(7):
        k = i / 7
        x = layer(x, tink(2400, 0.06, 0.15), -14 + 4 * k, appear + turn * (1 - (1 - k) ** 1.6))
    bell = strike(1.6, brass(note(45), 1.2), 0.0008, 0.3, (1500, 6000))
    x = layer(x, bell, -4, hit)
    return layer(x, chime([1047, 1319, 1568], 0.03, 0.6), -9, hit + 0.02)


def sig_necropolis():
    """ネクロポリス:墓石が石をこすってせり上がり、ひびの走る音のあと、低い打点で砂が噴き出す。"""
    rise, crack = 0.34, 0.18
    hit = rise + crack
    x = np.zeros(n_of(hit + 1.0))
    x = layer(x, lowpass(scrape(rise, 200, 1800), 2500), -8, 0.0)
    x = layer(x, rec("impactMining_000.ogg"), -10, rise)
    x = layer(x, thump(0.6, 90, 40, 0.25), -2, hit)
    return layer(x, whoosh(1, 0.8), -12, hit + 0.02)


def sig_hold():
    """ホールド:丸盾が3枚寄って木の音で重なり、縁を燠火が回る間ぱちぱちと爆ぜて、真鍮の縁が鳴る。"""
    center, sides, rim = 0.14, 0.21, 0.3
    x = landing(1.5)
    x = layer(x, strike(0.3, wood(380, 0.07), 0.0008, 0.5, (1500, 5000)), -4, LAND_AT + center)
    x = layer(x, strike(0.3, wood(450, 0.06), 0.0008, 0.5, (1500, 5000)), -7, LAND_AT + sides)
    x = layer(x, strike(0.3, wood(470, 0.06), 0.0008, 0.5, (1500, 5000)), -8, LAND_AT + sides + 0.025)
    crackle = sand(rim, 160, 1500, 7000, lambda t: np.sin(np.clip(t / rim, 0, 1) * np.pi))
    x = layer(x, crackle, -12, LAND_AT + rim)
    return layer(x, strike(1.0, brass(660, 0.6), 0.0004, 0.3, (3000, 9000)), -10, LAND_AT + rim + 0.04)


def sig_bastion():
    """バスティオン:重く落ち、石の控え壁が擦れてせり上がり、ひびが爆ぜて、鉄のかすがいが「がん」と打ち込まれる。"""
    raise_, crack, cramp = 0.24, 0.14, 0.14
    x = landing(1.7, heavy=True)
    x = layer(x, grind(0.8), -8, HEAVY_LAND_AT + 0.02)
    cracks = np.zeros(n_of(crack + 0.2))
    for _ in range(8):
        piece = strike(0.1, wood(RNG.uniform(1200, 2200), 0.012), 0.0001, 0.8, (2000, 7000))
        at(cracks, piece, crack * RNG.uniform(0.0, 1.0), RNG.uniform(0.4, 1.0))
    x = layer(x, cracks, -9, HEAVY_LAND_AT + raise_)
    hit = HEAVY_LAND_AT + raise_ + crack + cramp
    x = layer(x, rec("impactMetal_heavy_001.ogg"), -1, hit)
    return layer(x, strike(0.9, brass(1180, 0.5), 0.0003, 0.4, (3000, 9000)), -9, hit + 0.01)


def sig_chaser():
    """チェイサー:着地の直前に火矢が風を切って駆け抜け、炎がごうと唸って、足元に火の筋が残ってはぜる。"""
    fly = 0.3
    start = LAND_AT - fly * 0.6
    x = landing(1.2)
    x = layer(x, whoosh(2, 1.3), -3, start)
    roar = sand(fly, 900, 300, 2500, lambda t: np.sin(np.clip(t / fly, 0, 1) * np.pi))
    x = layer(x, roar, -10, start + 0.04)
    trail = sand(0.36, 180, 1500, 7000, lambda t: np.exp(-t / 0.15))
    return layer(x, trail, -13, LAND_AT + 0.02)


## カリヨンの鐘が順に鳴る間隔と、最初の鐘の打点(`carillon_entrance.gd` の APPEAR・STEP)。
CARILLON_FIRST = HEAVY_LAND_AT + 0.1 + 0.02
CARILLON_STEP = 0.06


def sig_carillon():
    """カリヨン:重く落ち、梁の七つの鐘が大きな鐘から小さな鐘へ順に鳴って、音階を一息に駆け上がる。"""
    x = landing(2.2, heavy=True)
    for i, midi in enumerate([72, 74, 76, 77, 79, 81, 84]):
        x = layer(x, hand_bell(midi, 1.4, 1.0 - 0.06 * i), -6, CARILLON_FIRST + CARILLON_STEP * i)
    return x


## クロックワークの歯車が回り始める位置と、小さな歯車が一つ早く回って止まる位置(`clockwork_entrance.gd`)。
CLOCKWORK_TURN_AT = LAND_AT + 0.12
CLOCKWORK_CLICK_AT = CLOCKWORK_TURN_AT + 0.42 + 0.02


def sig_clockwork():
    """クロックワーク:着地し、真鍮の歯車がかたかたと噛み合って回り、最後に「かちり」と一つ進んで小さく鳴る。"""
    x = landing(1.4)
    ticks = 7
    for i in range(ticks):
        time = CLOCKWORK_TURN_AT + (CLOCKWORK_CLICK_AT - CLOCKWORK_TURN_AT - 0.06) * i / (ticks - 1)
        x = layer(x, strike(0.08, brass(2300 + 60 * (i % 2), 0.02), 0.0002, 0.5, (3000, 9000)), -10, time)
    x = layer(x, strike(0.3, brass(1500, 0.08), 0.0002, 0.7, (3000, 9000)), -3, CLOCKWORK_CLICK_AT)
    return layer(x, hand_bell(88, 1.0, 0.8), -9, CLOCKWORK_CLICK_AT + 0.05)



## ミーティアの岩が空を落ちてくる長さ(`meteor_entrance.gd` の FALL。着地は重い着地の打点)。
METEOR_FALL = 0.3


def sig_meteor():
    """ミーティア:燃える岩が風を裂いてごうと唸りながら落ち、重く着地して、足元で火薬のようにばちばちと爆ぜる。"""
    start = HEAVY_LAND_AT - METEOR_FALL
    x = landing(1.6, heavy=True)
    x = layer(x, whoosh(3, 0.8), -4, start)
    roar = sand(METEOR_FALL, 700, 150, 1800, lambda t: np.clip(t / METEOR_FALL, 0, 1) ** 2)
    x = layer(x, roar, -8, start)
    x = layer(x, thump(1.0, 70, 30, 0.35, width=0.003), -2, HEAVY_LAND_AT)
    crackle = np.zeros(n_of(0.5))
    for _ in range(14):
        piece = strike(0.08, wood(RNG.uniform(1500, 3200), 0.01), 0.0001, 0.9, (2500, 9000))
        at(crackle, piece, 0.4 * RNG.uniform(0.0, 1.0) ** 1.6, RNG.uniform(0.3, 1.0))
    return layer(x, crackle, -9, HEAVY_LAND_AT + 0.02)

## シビルの霊気が立ちのぼる長さと、星図が5つの星を結ぶ長さ(`sibyl_entrance.gd` の RISE・CHART)。
SIBYL_RISE = 0.24
SIBYL_CHART = 0.24


def sig_sibyl():
    """シビル:着地し、霊気がすうっと立ちのぼり、頭上で星が一つずつ灯るたびに硝子の粒が高く鳴って、最後の星がきらりと瞬く。"""
    x = landing(1.8)
    x = layer(x, whoosh(1, 1.4), -14, LAND_AT)
    star_at = LAND_AT + SIBYL_RISE
    x = layer(x, chime([2093, 2349, 2637, 3136, 3520], SIBYL_CHART / 4, 0.55), -9, star_at)
    return layer(x, tink(5274, 0.9), -5, star_at + SIBYL_CHART)


## スルースの橋脚がせり上がる長さ・門扉が落ちる長さ・水が溜まる長さ(`sluice_entrance.gd` の RAISE・DROP・FILL)。
SLUICE_RAISE = 0.16
SLUICE_DROP = 0.12
SLUICE_FILL = 0.26


def sig_sluice():
    """スルース:着地し、石の橋脚が「ごり」とせり上がり、板の門扉が「ごとん」と落ちて閉じ、扉の向こうに水がこぽこぽと溜まって、最後に一滴だけ「ぽつ」と落ちる。"""
    x = landing(1.6)
    x = layer(x, grind(0.9), -12, LAND_AT)
    shut = LAND_AT + SLUICE_RAISE + SLUICE_DROP
    x = layer(x, strike(0.4, wood(170, 0.12), 0.003, 0.4, (800, 3000)), -6, shut)
    x = layer(x, bubbles(SLUICE_FILL + 0.1, 14, 300, 900, SLUICE_FILL * 0.6), -14, shut)
    return layer(x, bubbles(0.12, 1, 1100, 1200, 0.02), -9, shut + SLUICE_FILL)



## リーチの這い出す長さと噛みつく長さ(`leech_entrance.gd` の CRAWL・BITE)。
LEECH_CRAWL = 0.3
LEECH_BITE = 0.16


def sig_leech():
    """リーチ:着地し、ぬめった体が台座の上をくちゅくちゅと這い、吸盤が「ちゅぷ」と吸いついて、赤い滴が一つ「ぽつ」と落ちる。"""
    x = landing(1.5)
    x = layer(x, lowpass(bubbles(LEECH_CRAWL, 7, 180, 420, LEECH_CRAWL * 0.5), 1200), -14, LAND_AT)
    bite = LAND_AT + LEECH_CRAWL
    x = layer(x, thump(0.18, 260, 120, 0.05, width=0.003), -8, bite)
    x = layer(x, bubbles(0.1, 1, 500, 560, 0.01), -10, bite + 0.01)
    return layer(x, bubbles(0.12, 1, 1100, 1200, 0.02), -12, bite + LEECH_BITE * 0.5 + 0.12)


## メイルストロムの渦が巻き起こる長さ・管が伸びる長さ・吸う長さ(`maelstrom_effect.gd` の FORM・REACH・DRINK)。
MAELSTROM_FORM = 0.2
MAELSTROM_REACH = 0.2
MAELSTROM_DRINK = 0.24


def sig_maelstrom():
    """メイルストロム:低い唸りとともに渦が巻き起こり、管を伝って水がごぼごぼと吸われ、最後に渦の目が低く「どぅん」と呑み込む。"""
    drink = MAELSTROM_FORM + MAELSTROM_REACH
    hit = drink + MAELSTROM_DRINK + 0.24
    x = np.zeros(n_of(hit + 1.4))
    x = layer(x, pitch(whoosh(1, 0.6), 0.7), -8, 0.0)
    x = layer(x, lowpass(scrape(hit, 60, 400), 700), -10, 0.0)
    x = layer(x, bubbles(hit - drink, 16, 150, 500, (hit - drink) * 0.5), -10, drink)
    x = layer(x, thump(1.0, 70, 32, 0.4, width=0.004), -9, hit)
    x = layer(x, bubbles(0.35, 8, 400, 1400, 0.04), -4, hit)
    return layer(x, whoosh(2, 0.7), -12, hit - 0.08)

## パイパーの笛が現れるまでと、最初の音符が駒へ届くまで(`piper_effect.gd` の APPEAR・FLIGHT)。
PIPER_APPEAR = 0.14
PIPER_FLIGHT = 0.28


def flute(midi, dur, amp=1.0):
    """息の混じった木の笛の1音。基音に弱い倍音と、帯を絞った息の音を重ね、伸ばすほど小さく揺らす。"""
    t = t_axis(dur)
    f = note(midi) * (1.0 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.15, 0, 1))
    phase = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(phase) + 0.28 * np.sin(2 * phase) + 0.1 * np.sin(3 * phase)
    breath = bandpass(RNG.standard_normal(len(t)), note(midi) * 0.8, note(midi) * 2.5) * 0.18
    env = np.clip(t / 0.025, 0, 1) * np.clip((dur - t) / 0.06, 0, 1)
    return amp * (tone + breath) * env


def sig_piper():
    """パイパー:木の笛が誘うように4つの音を上がって吹き、最後の音を揺らして伸ばすあいだに、音符が駒へ届いて鈴がきらめく。"""
    lead = PIPER_APPEAR * 0.4
    x = sequence(flute, [(lead, 76, 0.8, 0.12), (lead + 0.11, 79, 0.85, 0.12), (lead + 0.22, 81, 0.9, 0.12), (lead + 0.33, 83, 1.0, 0.44)], 1.4)
    return layer(x, chime([1976, 2637], 0.03, 0.3), -12, PIPER_APPEAR + PIPER_FLIGHT)


## トールの遮断棒が倒れきるまでと、硬貨が箱へ落ちるまで(`toll_entrance.gd` の SWING・COIN)。
TOLL_SWING = 0.22
TOLL_COIN = 0.34


def sig_toll():
    """トール:着地し、遮断棒が「ぶん」と倒れて「がたん」と止まり、跳ねた硬貨が回って箱へ「ちゃりん」と落ちる。"""
    x = landing(1.4)
    x = layer(x, whoosh(2, 1.3), -14, LAND_AT)
    swing = LAND_AT + TOLL_SWING
    x = layer(x, strike(0.5, wood(180, 0.12), 0.003), -6, swing)
    x = layer(x, thump(0.2, 140, 80, 0.06, width=0.003), -10, swing)
    coin = LAND_AT + TOLL_SWING * 0.6 + TOLL_COIN
    x = layer(x, strike(0.8, brass(1900, 0.5), 0.0003), -8, coin)
    return layer(x, tink(3100, 0.25), -14, coin + 0.06)


## フェンサーの突きと払い(`fencer_entrance.gd` の LUNGE・PARRY)。払いの刃が光るのは払いの6割の時点。
FENCER_LUNGE = 0.14
FENCER_PARRY = 0.2


def sig_fencer():
    """フェンサー:着地し、細剣が「ひゅっ」と突き出て、引き戻しざまに刃を払って「しゃりん」と鳴る。"""
    x = landing(1.2)
    x = layer(x, whoosh(3, 1.5), -6, LAND_AT - 0.02)
    parry = LAND_AT + FENCER_LUNGE
    x = layer(x, rec("drawKnife3.ogg", 0.05, 0.4), -10, parry)
    ring = parry + FENCER_PARRY * 0.6
    x = layer(x, strike(0.8, brass(2400, 0.3), 0.0002), -12, ring)
    return layer(x, tink(4300, 0.25), -16, ring + 0.02)


## スカウトの三脚が立つ・筒が伸びる長さ(`scout_entrance.gd` の RAISE・EXTEND)。レンズが光るのは伸びきった時点。
SCOUT_RAISE = 0.14
SCOUT_EXTEND = 0.14


def sig_scout():
    """スカウト:着地し、三脚が「とん」と立って、真鍮の筒が「しゅっ」と伸び、レンズが「ちん」と光る。"""
    x = landing(1.2)
    stand = LAND_AT + SCOUT_RAISE * 0.6
    x = layer(x, strike(0.3, wood(420, 0.08), 0.002), -12, stand)
    slide = LAND_AT + SCOUT_RAISE
    x = layer(x, highpass(scrape(SCOUT_EXTEND, 2500, 7000), 1800), -16, slide)
    glint = slide + SCOUT_EXTEND
    x = layer(x, strike(0.6, brass(2800, 0.25), 0.0002), -14, glint)
    return layer(x, tink(4600, 0.3), -16, glint + 0.03)


## ミラージュの陽炎が広がる長さと、駒が揺らいで入れ替わるまで(`mirage_effect.gd` の SHIMMER・WAVER)。
MIRAGE_SHIMMER = 0.26
MIRAGE_WAVER = 0.3


def sig_mirage():
    """ミラージュ:陽炎が「ふわぁ」と立ちのぼり、硝子の粒が揺らぐようにきらめいて、入れ替わる瞬間に澄んだ和音が鳴る。"""
    hit = MIRAGE_SHIMMER + MIRAGE_WAVER
    x = np.zeros(n_of(hit + 1.4))
    x = layer(x, pitch(whoosh(1, 0.6), 0.8), -6, 0.0)
    x = layer(x, chime([1320, 1568, 1760, 1976, 2349], MIRAGE_WAVER / 5.0, 0.3), -10, MIRAGE_SHIMMER)
    x = layer(x, whoosh(2, 0.8), -12, hit - 0.12)
    return layer(x, chime([1046, 1318, 1568], 0.012, 0.6), -6, hit)


## ヤヌスの牌が現れる・半回転する・筋が行き交う長さ(`janus_effect.gd` の APPEAR・TURN・SWAP)。
JANUS_APPEAR = 0.1
JANUS_TURN = 0.24
JANUS_SWAP = 0.3


def sig_janus():
    """ヤヌス:金銀の牌が「きぃん」と回り、2本の筋が「ひゅうっ」と行き交って、届くと低い金と高い銀の鐘が重なって鳴る。"""
    hit = JANUS_APPEAR + JANUS_TURN + JANUS_SWAP
    x = np.zeros(n_of(hit + 1.6))
    x = layer(x, strike(0.8, brass(1700, 0.4), 0.0003), -4, JANUS_APPEAR)
    x = layer(x, whoosh(3, 1.1), -8, JANUS_APPEAR + JANUS_TURN)
    x = layer(x, pitch(whoosh(3, 1.1), 0.8), -10, JANUS_APPEAR + JANUS_TURN + 0.05)
    x = layer(x, strike(1.4, brass(660, 0.9), 0.0006), -2, hit)
    return layer(x, strike(1.2, glass(1980, 0.6), 0.0002), -6, hit + 0.02)


SIGNATURES = [
    sig_freeze, sig_relic, sig_middle, sig_phase, sig_grain, sig_dash, sig_shield, sig_sand,
    sig_watcher, sig_glass, sig_vamp, sig_drill, sig_lance, sig_twin, sig_lock, sig_gate,
    sig_poison, sig_guard, sig_mirror, sig_wall, sig_bypass, sig_colossus,
    sig_obelisk, sig_tower, sig_anchor, sig_sage, sig_grimoire,
    sig_maestro, sig_zero_hour, sig_necropolis,
    sig_hold, sig_bastion, sig_chaser, sig_carillon, sig_clockwork, sig_meteor,
    sig_sibyl, sig_sluice, sig_leech, sig_maelstrom, sig_piper, sig_toll, sig_fencer,
    sig_scout, sig_mirage, sig_janus,
]


def write_far(name, make, target_db, wet):
    """奥の丘の版。高い音が無いので、半分の細かさで書き出す。"""
    finish(name + "_far", far(make), target_db - FAR_DB, wet + FAR_WET, FAR_RATE)


# 奥の丘の版は、少し小さく、響きを多めに。
FAR_DB = 2.0
FAR_WET = 0.05
FAR_RATE = SR // 2

# 名前, 作り方, 目標の音量(dB), 部屋の響き。
SOUNDS = [
    ("hover", ui_hover, -32, 0.0),
    ("deal", deal, -36, 0.0),
    ("press", ui_press, -22, 0.05),
    ("shift", shift, -27, 0.10),
    ("card_reveal", reveal, -28, 0.05),
    ("card_melt", card_melt, -23, 0.10),
    ("run", run(), -24, 0.08),
    ("run_quick", run(QUICK_RATE), -24, 0.08),
    ("settle", settle, -30, 0.05),
    ("clash", clash, -19, 0.14),
    ("damage", damage, -18, 0.14),
    ("damage_heavy", lambda: damage(True), -15.5, 0.14),
    ("throw", throw, -25, 0.10),
    ("hurt_small", hurt(1), -19.5, 0.12),
    ("hurt_mid", hurt(3), -18.5, 0.12),
    ("hurt_large", hurt(6), -17.5, 0.12),
    ("glass_break", glass_break, -20, 0.16),
    ("poison_melt", poison_melt, -19, 0.12),
    ("recall", recall, -23, 0.12),
    ("spell_light", lambda: spell(True), -20, 0.14),
    ("spell", spell, -16.5, 0.16),
    ("turn_end", turn_end, -29, 0.20),
    ("turn_start", turn_start, -23, 0.20),
    ("match_start", match_start, -18, 0.18),
    ("board_open", board_open, -16.5, 0.18),
    ("turn_order", turn_order, -24, 0.18),
    ("vessel_shatter", vessel_shatter, -15.5, 0.20),
    ("result_win", result_win, -16, 0.20),
    ("result_lose", result_lose, -20, 0.20),
    ("gold", coins, -25, 0.08),
    ("pack_open", pack_open, -18.5, 0.16),
    ("star", star, -25.0, 0.14),
    ("rank_fill", rank_fill, -24.0, 0.14),
    ("rank_up", rank_up, -18.5, 0.18),
    ("legend_rise", legend_rise, -22, 0.18),
    ("legend", legend, -16.5, 0.22),
]
SOUNDS += [("mana_%d" % (i + 1), mana(i), -29, 0.10) for i in range(len(MANA_STEPS))]
# 両方の丘で起きる音。
BOTH_SIDES = [
    ("flip", flip, -21, 0.12),
    ("unit_break", unit_break, -18.5, 0.16),
]
for step, weight_name in enumerate(("light", "mid", "heavy")):
    BOTH_SIDES += [
        ("rise_" + weight_name, rise(step), -26 + 1.5 * step, 0.12),
        ("place_" + weight_name, (lambda s: lambda: place(s))(step), -21 + step, 0.12),
    ]
for kind in VESSEL_BASE:
    for step, left in enumerate(VESSEL_LEVELS):
        ring = (lambda k, share: lambda: vessel(k, share))(kind, left)
        BOTH_SIDES.append(("vessel_%s_%d" % (kind, step), ring, -23, 0.12))


SIGNATURE_LEVELS = {
    "sig_chronos": (-17, 0.18), "sig_clocktower": (-18, 0.25),
    "sig_dash": (-20, 0.13), "sig_shield": (-19, 0.14),
}
SOUNDS += [
    (make.__name__, make, *SIGNATURE_LEVELS.get(make.__name__, (-18, 0.18)))
    for make in [sig_chronos, sig_clocktower] + SIGNATURES
]
JOBS = [(finish, sound) for sound in SOUNDS + BOTH_SIDES] + [(write_far, sound) for sound in BOTH_SIDES]
# 同時に合成する数。
WORKERS = 4


def build(index):
    write, sound = JOBS[index]
    write(*sound)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    wanted = sys.argv[2:]
    picked = [i for i, (_, s) in enumerate(JOBS) if not wanted or s[0].startswith(tuple(wanted))]
    with Pool(WORKERS) as pool:
        pool.map(build, picked, chunksize=4)
