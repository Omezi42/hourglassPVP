"""効果音の部品(GameDesign.md 9章 / Architecture.md 9章)。`build_sfx.py` と `sfx_signatures.py` が使う。

合成の音は「励振(何がどう当たったか) → 共鳴(何が鳴るか) → 部屋」の順に組む。
正弦波を直接足すのではなく、叩いた力の形(撥の硬さ)を共鳴フィルタへ通すため、
硬く当たれば高い響きまで鳴り、柔らかく当たれば丸くなるという差が自然に出る。
"""
import os
import zlib
from math import gcd
import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
RNG = np.random.default_rng(42)
SOURCES = os.path.join(os.path.dirname(__file__), "sfx_sources")

# 素材ごとの倍音比。木の板は両端自由の梁の理論値、硝子は薄い殻の実測に近い値、真鍮の小鈴は手鈴の部分音(短3度の tierce を含む)。
WOOD = [1.0, 2.756, 5.404, 8.933]
GLASS = [1.0, 2.32, 4.25, 6.63, 9.38]
BRASS = [1.0, 1.19, 1.5, 2.0, 2.51, 3.01, 4.15]


def reseed(name):
    """乱数の種を音の名前から決め直す。1つを直しても、ほかの音は変わらない。"""
    RNG.bit_generator.state = np.random.default_rng(zlib.crc32(name.encode())).bit_generator.state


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
    """撥が当たる力の形(面積1)。幅が狭い(硬い)ほど高い響きまで鳴らす。2/width Hz の高さは、谷に入って鳴らない。"""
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


def knock(kind, up=1.0, hold=1.0, dur=0.9, hard=1.0):
    """器の素材を1打。up は素材の高さの倍率、hold は余韻の長さの倍率。どの器にもガラスの胴がある。"""
    f = VESSEL_BASE[kind] * up
    modes = {
        "glass": lambda: glass(f, 0.30 * hold),
        "brass": lambda: brass(f, 0.45 * hold),
        "wood": lambda: wood(f, 0.07 * hold),
        "iron": lambda: material(f, IRON, [1, .7, .45, .3, .2], 0.16 * hold, 0.6, 0.004, 1.2),
        "stone": lambda: material(f, STONE, [1, .5, .3, .12], 0.045 * hold, 0.9, 0.004),
        "cloth": lambda: material(f, [1, 1.6], [1, .3], 0.03 * hold, 1.0, 0.004),
    }[kind]()
    x = strike(dur, modes, 0.0004 / hard, 0.25 * hard, (2500, 9000))
    if kind != "glass":
        x = layer(x, strike(dur, glass(1500 * up, 0.16 * hold), 0.0004), -14)
    return x


def vessel(kind, left):
    """器が鳴る。上に残った砂が多いほど低く詰まり、少ないほど高く細く伸びる。"""
    # 砂の量だけで高さが変わるよう、同じ素材は同じ叩き方で鳴らす。
    reseed(kind)
    return knock(kind, 2 ** ((0.6 - left) * 0.9), 0.55 + 0.9 * (1 - left))


def note(midi):
    """音の高さ(MIDIの番号)の周波数。"""
    return 440.0 * 2 ** ((midi - 69) / 12)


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


# 撥の幅 × 音の高さ。2 で鳴らなくなる(mallet())ので、その手前の柔らかい当たり。
CHORD_SOFTNESS = 0.9


def chord(notes, step, dur, fall):
    """日の和音。低い鉢から順に重ねる。どの鉢も同じ柔らかさで打ち、1つ上がるごとに fall dB ずつ静かにする。"""
    x = np.zeros(n_of(dur + step * len(notes)))
    for i, midi in enumerate(notes):
        at(x, bowl(midi, dur, 10 ** (-fall * i / 20), CHORD_SOFTNESS / note(midi)), step * i)
    return x


def far(make):
    """奥の丘(相手)で起きた音。少しこもって遠い。"""
    return lambda: lowpass(make(), 3600, 1)
