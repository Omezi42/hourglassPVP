"""カードの演出の音 `sig_*`(GameDesign.md 9章 / Architecture.md 9章)。`build_sfx.py` が書き出す。

演出が見せているもの(砂の像が立つ・回る・落ちる・砕ける)だけを、砂と器の部品で鳴らす。
駒が立ち上がる音・据わる音と、効果が当たった結果の音は入れない(駒の動きの節目と着弾で、別に鳴るため)。
打点の秒は `scripts/ui/signature/moves/{id}_*.gd` の `at()` と同じ値。演出の秒を変えたら両方を直す。
"""
from sfx_parts import *

# SandActor の進み方。
CURVES = {
    "soft": lambda k: k * k * (3 - 2 * k),
    "out": lambda k: 1 - (1 - k) ** (1 / 0.42),
    "in": lambda k: k ** 2.4,
}


class Score:
    """1枚ぶんの音。演出と同じ秒へ部品を置く。"""

    def __init__(self, seconds=1.6):
        self.x = np.zeros(n_of(seconds))

    def add(self, time, sound, db=0.0):
        """聞こえる大きさを揃えてから、いちばん目立つ音(0dB)より db だけ小さくして置く。"""
        at(self.x, sound, time, 10 ** ((db - loudness_db(sound)) / 20))
        return self


def turning(start, seconds, count, curve):
    """`curve` で回る物が、回りきるまでの角度を count 等分した秒。"""
    k = np.linspace(0, 1, 2000)
    return start + seconds * np.interp(np.arange(1, count + 1) / count, CURVES[curve](k), k)


# ---- 砂の動き ----

def gather(d, mass=.25):
    """砂が寄って像になる。"""
    env = lambda t: ease(t, 0, d) * (1 - ease(t, d - .02, d + .06))
    return drift(d + .08, env, mass, 700 - 400 * mass, 11000)


def crumble(d, mass=.4):
    """像が砂へほどけて落ちる。"""
    env = lambda t: ease(t, 0, .03) * np.exp(-np.clip(t - d * .4, 0, None) / (d * .45))
    return drift(d + .25, env, mass, 350, 9000)


def rush(d, mass=.5, lo=250, hi=9000):
    """速くなりながら来て、着いたところで切れる。"""
    return drift(d + .03, lambda t: ease(t, 0, d) ** 1.6 * (1 - ease(t, d, d + .03)), mass, lo, hi)


def sweep(d, peak, mass=.5, lo=300, hi=9000):
    """目の前を通り過ぎる。peak がいちばん近い秒。"""
    return drift(d, lambda t: ease(t, 0, peak) ** 1.5 * (1 - ease(t, peak, d)), mass, lo, hi)


def spout(d, mass=.6):
    """砂が噴き上がる。"""
    env = lambda t: np.clip(t / .012, 0, 1) * (1 - .4 * ease(t, 0, d)) * np.exp(-np.clip(t - d, 0, None) / .07)
    return drift(d + .3, env, mass, 260, 9000)


def grate(d, mass=.8, rate=15):
    """砂の柱や石が、引っかかりながらせり上がる「ずずず」。"""
    def env(t):
        catch = .35 + .65 * np.abs(np.sin(np.pi * (rate * t + rate * .4 * t * t)))
        return ease(t, 0, .04) * (1 - ease(t, d - .03, d + .04)) * catch
    return drift(d + .06, env, mass, 140, 5200)


def slam(mass=1.0):
    """重い物が砂へ落ちる。"""
    low = boom(1.0, 100 - 16 * mass, 46 - 9 * mass, .09 + .12 * mass, .002)
    return layer(low, splash(.8, .06 + .07 * mass, .55 + .4 * mass), -3)


def flap(mass=.5):
    """布や羽がひと打ちする。"""
    return drift(.12, lambda t: np.sin(np.pi * np.clip(t / .10, 0, 1)) ** 2, mass, 160, 3200)


def swell(d, peak):
    """`sing()` に渡す、ふくらんでしぼむ形。"""
    return lambda t: ease(t, 0, peak) * (1 - ease(t, peak, d))


def sing(midi, d, env, breath=-9):
    """砂が鳴く。細い砂の流れをガラスの胴の響きへ通した、息のまじる音。"""
    flow = drift(d + .25, env, .2, 200, 12000)
    f = note(midi)
    tone = resonate(flow, [(f, 1, .12), (f * 2.32, .30, .06), (f * 4.25, .10, .03)])
    return layer(highpass(tone, f * .7, 3), flow, breath)


# ---- 登場 ----

def sig_bastion():
    """重く落ち、左右から城壁がせり上がって石どうしがかみ合い、胸壁に燠がはぜて崩れる。"""
    s = Score().add(.36, slam()).add(.46, grate(.18, .9), -6)
    s.add(.74, knock("stone", .75, 1.2), -4).add(.74, boom(.4, 150, 80, .05), -6)
    s.add(.76, grains(.3, 9, 1500, 4200, .0, .018), -17)
    return s.add(.90, crumble(.20, .85), -10).x


def sig_bypass():
    """砂の迷路が浮かび、光の筋が角を4つ曲がって相手の側へ抜ける。"""
    s = Score(1.5).add(.30, gather(.20, .3), -8)
    for i in range(4):
        s.add(.46 + .09 * i, sweep(.13, .08, .15, 1200, 11000), -4 - i)
        s.add(.55 + .09 * i, knock("glass", note((79, 83, 86, 91)[i]) / 1500, .35, .5), -4 + i)
    return s.add(.96, crumble(.14, .1), -14).x


def sig_carillon():
    """重く落ち、七つの鐘が左の大きな鐘から右の小さな鐘へ順に鳴る。"""
    s = Score(2.2).add(.36, slam())
    for i, midi in enumerate((74, 76, 79, 81, 83, 86, 88)):
        s.add(.50 + .065 * i, strike(1.3, brass(note(midi), .42), .0005), -4 - .4 * i)
    return s.add(.96, crumble(.18, .3), -17).x


def sig_chaser():
    """狼が炎の尾を引いて左から右へ駆け抜け、歯を噛み合わせる。"""
    s = Score(1.4)
    fire = lambda t: ease(t, 0, .22) ** 1.5 * (1 - ease(t, .22, .46)) * (.6 + .4 * np.sin(2 * np.pi * 17 * t))
    s.add(.06, drift(.5, fire, .8, 160, 2600), -1).add(.06, sweep(.46, .24, .4), -3)
    s.add(.55, knock("stone", 2.6, .5, .3), -5).add(.565, knock("stone", 2.2, .5, .3), -7)
    return s.add(.62, crumble(.18, .3), -11).add(.60, grains(.3, 7, 1500, 3800, 0, .03), -18).x


def sig_chronos():
    """重く落ち、足元の文字盤が歯を刻みながら一回りして、噛み合って止まる。"""
    s = Score(1.9).add(.36, slam()).add(.40, gather(.16, .35), -13)
    for i, t in enumerate(turning(.44, .44, 12, "out")[:-1]):
        s.add(t, knock("brass", 2.5 + .3 * (i % 2), .12, .2), -13)
    s.add(.88, knock("brass", .62, 1.0), -4).add(.88, knock("iron", .7, .5, .5), -6)
    return s.add(.88, boom(.4, 160, 88, .05), -6).add(1.0, crumble(.18, .3), -17).x


def sig_clockwork():
    """大小三つの歯車が噛み合って回り、小さな歯車がカチリと弾んで止まる。"""
    s = Score(1.6)
    for i, up in enumerate((1.5, 2.1, 3.0)):
        s.add(.30 + .06 * i, gather(.14, .15), -14)
        for k, t in enumerate(turning(.32 + .06 * i, .52 - .06 * i, 6 + 2 * i, "soft")):
            s.add(t, knock("brass", up * (1 + .06 * (k % 2)), .10, .15), -9 - 2 * i)
    s.add(.84, knock("iron", 2.1, .45, .4, 1.5), 0).add(.89, knock("iron", 2.6, .30, .4), -5)
    return s.add(.86, grains(.3, 6, 2600, 5600, 0, .025), -15).add(.98, crumble(.18, .15), -15).x


def sig_colossus():
    """とびきり重く落ち、地響きが二重に広がって、砂の柱が順に噴き上がる。"""
    s = Score(1.8).add(.36, slam(1.25))
    for i in range(1, 3):
        s.add(.36 + .10 * i, boom(.8, 78 - 8 * i, 40, .18, .012), -5 - 2 * i)
    for i in range(3):
        s.add(.44 + .10 * i, spout(.12, .9 - .15 * i), -5 - 2 * i)
    return s.add(.76, knock("iron", .5, .9), -13).add(.84, crumble(.22, .5), -14).x


# `dash_entrance.gd` の RUN。
DASH_RUN = 0.22


def sig_dash():
    """砂を蹴って走り込み、くぼみで急に止まって、砂が前へ飛ぶ。"""
    s = Score(1.1).add(0, rush(DASH_RUN, .55, 300), -2)
    return s.add(DASH_RUN, splash(.45, .10, .60)).add(DASH_RUN, boom(.3, 170, 95, .04, .003), -6).x


def sig_drill():
    """錐が渦を巻いて立ち、回りながら砂へねじ込まれて、石くずが噴き上がる。"""
    s = Score(1.5)
    whirl = lambda t: ease(t, 0, .24) * (1 - ease(t, .38, .43)) * (.5 + .5 * np.sin(2 * np.pi * (14 + 34 * t) * t))
    s.add(0, drift(.45, whirl, .35, 700, 10000), -5).add(.40, slam(.45), 0)
    bore = lambda t: ease(t, 0, .03) * (1 - ease(t, .26, .44)) * (.4 + .6 * np.abs(np.sin(np.pi * 46 * t)))
    grind = drift(.46, bore, .9, 200, 6000)
    s.add(.40, layer(grind, resonate(grind, material(900, IRON, [1, .7, .45, .3, .2], .012, .4)), 1), -2)
    return s.add(.42, spout(.28, .5), -8).add(.44, grains(.5, 12, 900, 2600, 0, .032), -10).x


def sig_fencer():
    """剣士が踏み込んで突き、剣先から砂が一筋に走る。"""
    s = Score(1.3).add(.26, gather(.10, .15), -13).add(.44, rush(.09, .35, 500, 10000), -5)
    s.add(.52, knock("iron", 2.9, .55, .7, 1.4)).add(.52, sweep(.16, .03, .05, 3000, 13000), -4)
    return s.add(.53, splash(.25, .04, .3), -9).add(.64, crumble(.18, .1), -15).x


def sig_freeze():
    """霜がひびのように這い上がり、雪の結晶が開いて、凍った砂が落ちる。"""
    s = Score(1.7)
    for i in range(13):
        t = .32 + .30 * (i / 12) ** .8 + RNG.uniform(-.008, .008)
        s.add(t, knock("glass", 1.5 + .09 * i + RNG.uniform(-.1, .1), .08, .15, 1.6), -9 + .3 * i)
    s.add(.32, sweep(.34, .26, .05, 3500, 13000), -10)
    s.add(.62, knock("glass", note(91) / 1500, 1.3)).add(.66, knock("glass", note(98) / 1500, 1.0), -6)
    return s.add(.86, shards(.5, 9, 3200, 8000, .09), -11).add(.86, crumble(.24, .1), -13).x


def sig_gate():
    """門柱がせり上がり、横木が落ちて渡り、ひと呼吸おいて砂へ沈む。"""
    s = Score(1.6).add(.06, grate(.22, .9), -4).add(.30, rush(.12, .5), -10)
    s.add(.42, knock("stone", .62, 1.5)).add(.42, slam(.6), -1).add(.425, knock("wood", .8, .8, .4), -6)
    return s.add(.72, crumble(.28, .8), -9).x


def sig_glass():
    """透き通ったグラスが立ち、縁を照りがなぞって、星がきらりと瞬く。"""
    s = Score(1.7).add(.10, gather(.22, .1), -12).add(.34, knock("glass", note(83) / 1500, .9), -6)
    s.add(.36, sing(95, .20, swell(.24, .16), -14), -9)
    s.add(.55, knock("glass", note(100) / 1500, 1.1)).add(.57, knock("glass", note(103) / 1500, .8), -7)
    return s.add(.72, crumble(.24, .05), -17).x


def sig_grain():
    """砂粒が3粒、ぽつぽつと落ちて跳ねる。"""
    s = Score(1.3)
    for i in range(3):
        hit = .32 + .20 * i
        s.add(hit, knock("wood", (3.4, 3.9, 3.0)[i], .22, .2)).add(hit, splash(.2, .025, .05), -5)
        s.add(hit + .20, grains(.12, 2, 2600, 4200, 0, .04), -15)
    return s.x


def sig_guard():
    """大きな兜が降りて足元へどっしり据わり、砂が左右へ押し出される。"""
    s = Score(1.7).add(0, gather(.18, .4), -13).add(.20, rush(.12, .7), -8)
    s.add(.32, knock("iron", .52, 1.4)).add(.32, slam(.75), 0).add(.33, sweep(.42, .05, .7), -7)
    return s.add(.68, crumble(.32, .7), -10).x


def sig_hold():
    """盾が3枚、順に寄って重なり合い、縁を光がひと回りする。"""
    s = Score(1.6)
    for i, up in enumerate((1.15, 1.0, .80)):
        meet = .52 + .07 * i
        s.add(meet - .12, rush(.12, .4), -11).add(meet, knock("iron", up, .45, .6), -4 + 2 * i)
        s.add(meet, splash(.25, .035, .5), -8 + i)
    s.add(.68, sing(86, .22, swell(.24, .12), -10), -10)
    return s.add(.88, crumble(.24, .6), -11).x


def sig_lance():
    """槍が遠くから一直線に走って駒の前を突き抜け、砂の面をかすって消える。"""
    s = Score(1.2).add(.04, sweep(.46, .26, .35, 500, 11000)).add(.04, sweep(.46, .26, .8, 180, 1200), -4)
    s.add(.29, knock("iron", 2.3, .7, .7), -5).add(.31, sweep(.24, .04, .3, 900, 9000), -6)
    return s.add(.46, crumble(.22, .1), -15).x


def sig_leech():
    """蛭が縮んでは伸びて這い進み、首をもたげて噛みつく。"""
    s = Score(1.5)
    for i in range(3):
        push = lambda t: np.sin(np.pi * np.clip(t / .12, 0, 1)) ** 1.5
        s.add(.42 + .13 * i, drift(.13, push, .85, 160, 1500 + 250 * i), -4 + i)
    s.add(.80, sweep(.10, .07, .3), -12)
    s.add(.91, knock("stone", 2.3, .5, .3), -3).add(.92, bubbles(.25, 9, 380, 1100, .03), -5)
    return s.add(.92, splash(.35, .06, .7)).add(.98, crumble(.16, .4), -13).x


def sig_lock():
    """掛け金が落ちて南京錠へカチリと噛み合い、錠が弾む。"""
    s = Score(1.3).add(.06, gather(.20, .3), -13).add(.30, rush(.10, .2), -14)
    s.add(.40, knock("iron", 2.5, .22, .3, 1.5)).add(.432, knock("iron", 1.05, .40, .5, 1.3), -1)
    s.add(.432, boom(.3, 210, 120, .035, .002), -6).add(.40, splash(.2, .03, .3), -10)
    return s.add(.60, crumble(.24, .5), -11).x


def sig_maestro():
    """指揮棒が弧を描いて振り下ろされ、五線が広がって、フォルテの和音がひとつ鳴る。"""
    s = Score(1.9).add(.32, sweep(.16, .08, .05, 1500, 12000), -11).add(.46, rush(.12, .15, 900, 12000), -7)
    s.add(.58, slam(.25), -5)
    for i, midi in enumerate((67, 71, 74, 79, 83)):
        s.add(.58, knock("wood", note(midi) / 420, 2.4, .7), -5)
        s.add(.58 + .012 * i, sing(midi, .32, lambda t: ease(t, 0, .02) * np.exp(-t / .14), -14), -7)
    return s.add(.78, crumble(.24, .2), -15).x


# `meteor_entrance.gd` の FALL。
METEOR_FALL = 0.32


def sig_meteor():
    """空から岩がうなりを上げて落ち、砂丘へ突き刺さって砕ける。"""
    s = Score(1.9).add(0, rush(METEOR_FALL, .5, 400, 8000), -6).add(0, rush(METEOR_FALL, 1.0, 120, 900), -5)
    s.add(METEOR_FALL, slam(1.25)).add(METEOR_FALL, knock("stone", .45, 1.4, .6), -4)
    s.add(METEOR_FALL + .01, shards(.4, 10, 700, 2600, .05), -10)
    return s.add(METEOR_FALL + .10, crumble(.40, 1.0), -7).add(.45, grains(.6, 10, 900, 2600, 0, .045), -15).x


def sig_middle():
    """紫の砂の玉が5つ灯り、輪を描いて吸い込まれて、髑髏が浮かぶ。"""
    s = Score(1.7)
    for i in range(5):
        s.add(.12 + .05 * i, knock("glass", note((74, 73, 70, 69, 67)[i]) / 1500, .30, .4), -8)
    whirl = lambda t: ease(t, 0, .40) ** 1.3 * (1 - ease(t, .45, .48)) * (.6 + .4 * np.sin(2 * np.pi * (4 + 8 * t) * t))
    s.add(.36, drift(.50, whirl, .4, 500, 10000), -5)
    s.add(.81, slam(.4), 0).add(.82, sing(55, .30, swell(.34, .08), -8), -5)
    return s.add(.98, crumble(.18, .2), -15).x


def sig_mirror():
    """手鏡が立って照りがよぎり、飛んできた砂の筋を斜め上へ跳ね返す。"""
    s = Score(1.6).add(.04, gather(.22, .2), -13).add(.36, rush(.20, .1, 1200, 12000), -6)
    s.add(.56, knock("glass", note(88) / 1500, 1.0, .9, 1.5)).add(.56, splash(.2, .03, .2), -6)
    s.add(.58, sweep(.28, .03, .1, 2200, 13000), -7)
    return s.add(.80, crumble(.30, .5), -11).x


def sig_phase():
    """赤い稲妻が左右から走り、頭上で×に交差して閃く。"""
    s = Score(1.4)
    for i in range(2):
        s.add(.08 + .02 * i, gather(.14, .1), -13).add(.24 + .012 * i, rush(.10, .3, 700, 12000), -6)
        s.add(.34 + .012 * i, knock("iron", (3.1, 3.5)[i], .55, .7, 1.6), -2 * i)
    buzz = lambda t: ease(t, 0, .01) * np.exp(-t / .07) * (.3 + .7 * (np.sin(2 * np.pi * 58 * t) > 0))
    s.add(.34, drift(.25, buzz, .5, 400, 12000), -3).add(.34, boom(.3, 190, 90, .05, .002), -6)
    return s.add(.54, crumble(.28, .25), -11).x


def sig_poison():
    """紫の泡が3つふくらんで昇り、はじけて、頭上で髑髏の顔になる。"""
    s = Score(1.6)
    for i in range(3):
        pop = .46 + .09 * i
        s.add(.14 + .09 * i, bubbles(.34, 7, 260 + 60 * i, 700 + 120 * i, .16), -8)
        s.add(pop, bubbles(.10, 4, 700 + 200 * i, 1700 + 200 * i, .004), -1).add(pop, splash(.2, .03, .2), -8)
    s.add(.56, sing(58, .34, swell(.40, .20), -7), -6)
    return s.add(.86, drift(.45, lambda t: ease(t, 0, .03) * np.exp(-t / .13), .1, 1800, 9000), -7).x


def sig_relic():
    """足元から古い壺が掘り出されて傾き、口から明るい砂がこぼれて札になり、手札へ飛ぶ。"""
    s = Score(1.6).add(.30, spout(.10, .7), -4).add(.32, grate(.18, .6), -6)
    s.add(.56, knock("stone", 1.9, 1.6, .5), -1).add(.62, knock("stone", 1.6, 1.2, .5), -8)
    s.add(.60, grains(.35, 11, 2400, 5600, 0, .018), -6).add(.60, sweep(.24, .06, .1, 1500, 12000), -8)
    s.add(.70, knock("glass", note(91) / 1500, .7), -5)
    return s.add(.74, sweep(.32, .14, .1, 1800, 12000), -6).x


def sig_sage():
    """とんがり帽子が左右に揺れて舞い降り、頭に載って、つばの下から水色の玉が昇る。"""
    s = Score(1.6).add(.24, sweep(.18, .09, .25, 400, 5000), -7).add(.40, sweep(.18, .10, .3, 350, 4500), -6)
    s.add(.56, flap(.6)).add(.56, boom(.25, 190, 120, .03, .005), -5)
    for i, midi in enumerate((79, 83, 86)):
        s.add(.64 + .10 * i, sing(midi, .12, swell(.20, .05), -13), -5)
    return s.add(.92, knock("glass", note(91) / 1500, .7), -5).x


def sig_sand():
    """砂の輪が足元をひと回りしながら広がり、くぼみの縁から砂粒がさらさらとこぼれる。"""
    s = Score(1.3)
    ring = lambda t: ease(t, 0, .24) * (1 - ease(t, .34, .62)) * (.65 + .35 * np.sin(2 * np.pi * 3.2 * t))
    s.add(.06, drift(.70, ring, .35, 500, 11000))
    spill = lambda t: ease(t, 0, .08) * (1 - ease(t, .28, .62))
    return s.add(.30, drift(.70, spill, .08, 1500, 12000), -3).add(.36, grains(.6, 10, 2600, 5600, 0, .05), -13).x


def sig_scout():
    """望遠鏡が立って筒を振り上げ、光の筋が相手の山札へ伸びて、札が1枚光る。"""
    s = Score(1.5).add(.28, gather(.12, .2), -12)
    for i, t in enumerate((.42, .47, .52)):
        s.add(t, knock("brass", 1.7 + .35 * i, .16, .25), -4 + i)
    s.add(.56, sweep(.16, .12, .05, 2500, 13000), -6)
    return s.add(.68, knock("glass", note(88) / 1500, .8), -1).add(.72, knock("glass", note(95) / 1500, .7), -5).x


# `shield_entrance.gd` の RISE・HOLD・CRUMBLE。
SHIELD_RISE = 0.24
SHIELD_HOLD = 0.24
SHIELD_CRUMBLE = 0.30


def sig_shield():
    """砂が盛り上がって盾が突き立ち、ひと呼吸おいて砂に崩れる。"""
    s = Score(1.4).add(0, grate(SHIELD_RISE, .8), -5)
    s.add(SHIELD_RISE, knock("iron", .80, .8)).add(SHIELD_RISE, slam(.55), -1)
    return s.add(SHIELD_RISE + SHIELD_HOLD, crumble(SHIELD_CRUMBLE, .5), -9).x


def sig_sibyl():
    """占い師の姿が霧の中に浮かび、山札へ光の筋が伸びて、札が1枚光る。"""
    s = Score(1.8).add(.28, sing(67, .50, swell(.60, .28), -8), -3).add(.34, sing(74, .46, swell(.54, .28), -10), -5)
    s.add(.52, sweep(.20, .16, .05, 2500, 13000), -10)
    s.add(.70, knock("glass", note(86) / 1500, .9), -2).add(.82, knock("glass", note(93) / 1500, 1.0), 0)
    return s.add(.92, crumble(.22, .1), -17).x


def sig_sluice():
    """水道橋がせり上がり、上を水が走って溜まり、最後に一滴だけこぼれる。"""
    s = Score(1.6).add(.30, grate(.20, .5), -5)
    stream = lambda t: ease(t, 0, .10) * (1 - ease(t, .22, .42))
    s.add(.50, drift(.44, stream, .15, 900, 9000), -3).add(.50, bubbles(.42, 16, 700, 1900, .16), -5)
    return s.add(1.02, bubbles(.10, 1, 880, 900, .0), -1).add(1.02, knock("glass", note(86) / 1500, .5, .6), -3).x


def sig_toll():
    """遮断の柵が落ちて弾み、投げ込まれた金貨が柵の裏へ落ちる。"""
    s = Score(1.7).add(.42, rush(.12, .5), -9)
    s.add(.54, knock("wood", .55, 1.6, .5)).add(.54, slam(.45), -2).add(.64, knock("wood", .70, 1.0, .4), -8)
    for i in range(4):
        s.add(.58 + .065 * i, knock("brass", 4.3 + .25 * (i % 2), .08, .12), -14)
    s.add(.84, knock("brass", 3.4, .55)).add(.90, knock("brass", 3.9, .35, .6), -7)
    return s.add(.84, grains(.25, 6, 2600, 5200, 0, .025), -12).x


def sig_twin():
    """左右に立った同じ器の形が、順に駒へ重なる。1つ目より2つ目が高い。"""
    s = Score(1.5).add(.06, gather(.24, .3), -11)
    for i, up in enumerate((.70, .88)):
        meet = .42 + .16 * i
        s.add(meet - .14, rush(.14, .45), -9).add(meet, knock("glass", up, .7), -2 + 2 * i)
        s.add(meet, splash(.3, .05, .5), -4).add(meet, boom(.3, 180, 100, .04, .003), -7)
    return s.x


def sig_vamp():
    """コウモリが2匹、羽ばたきながら左右へ飛び去る。"""
    s = Score(1.4).add(.18, gather(.16, .2), -11)
    for k in range(6):
        for bat in range(2):
            t = .28 + .11 * k + .035 * bat
            s.add(t, flap(.55 - .15 * bat), -1.5 * abs(k - 1) - 2 * bat)
    s.add(.32, sweep(.60, .22, .1, 1500, 9000), -12)
    return s.add(.34, knock("glass", 2.9, .06, .1), -10).add(.45, knock("glass", 3.2, .06, .1), -12).x


def sig_wall():
    """重く落ち、石畳のひびが四方へ走って、低い石垣がせり上がる。"""
    s = Score(1.7).add(.30, slam(1.1))
    for i in range(6):
        s.add(.31 + .024 * i, knock("stone", 1.5 + .22 * (i % 3), .55, .2, 1.4), -7 - i)
    s.add(.34, grate(.18, 1.0), -4).add(.52, knock("stone", .60, 1.3, .5), -5)
    return s.add(.72, crumble(.32, .9), -9).add(.72, grains(.4, 8, 800, 2200, 0, .035), -16).x


def sig_watcher():
    """フクロウが止まり、左右を見渡しながら二声鳴いて、羽ばたいてほどける。"""
    s = Score(1.6).add(.06, gather(.22, .25), -11).add(.34, flap(.4), -8)
    for t, midi, d in ((.54, 67, .16), (.76, 64, .20)):
        s.add(t, sing(midi, d, swell(d, .06), -16), 0)
    return s.add(.90, flap(.5), -7).add(.98, flap(.4), -10).add(.90, crumble(.20, .15), -13).x


# ---- 効果(コスト6以上)。当たった結果の音が鳴る着弾の手前まで ----

def sig_anchor():
    """錨が鎖を鳴らして落ち、砂へ食い込む。波が砂の面を味方へ伝わる。"""
    s = Score()
    for i in range(7):
        s.add(.08 + .032 * i, knock("iron", 2.4 + .3 * (i % 3), .20, .15), -13)
    s.add(.16, rush(.14, .7), -8).add(.30, slam(.8)).add(.30, knock("iron", .55, 1.2), -2)
    return s.add(.32, sweep(.34, .24, .75, 180, 6000), -6).x


def sig_clocktower():
    """時計塔がせり上がり、鐘が三つ、だんだん大きく鳴って音の輪が相手へ届く。"""
    s = Score(2.2).add(0, grate(.20, .8), -9)
    for i in range(3):
        toll = layer(strike(1.6, brass(note(67), .34 + .12 * i), .0006, .5, (1500, 5000)), boom(.4, 150, 98, .06), -5)
        s.add(.24 + .14 * i, toll, -9 + 4.5 * i)
    return s.x


def sig_grimoire():
    """魔導書が開いてページがばらばらとめくれ、詠み文字が立ちのぼって、塊になって落ちる。"""
    s = Score(1.4).add(.14, flap(.8), -4).add(.14, boom(.25, 170, 105, .035, .005), -7)
    for i in range(5):
        s.add(.18 + .07 * i, layer(flap(.25), sweep(.10, .05, .05, 1800, 9000), -2), -5)
    for i, midi in enumerate((79, 81, 86)):
        s.add(.30 + .08 * i, sing(midi, .14, swell(.24, .06), -14), -5)
    s.add(.42, sweep(.34, .28, .4), -8)
    return s.add(.72, rush(.23, .75, 200, 9000), 0).x


def sig_janus():
    """泣き顔と笑い顔の面が分かれて両者へ飛び、砂が逆向きに行き交って入れ替わる。"""
    s = Score(1.5).add(0, gather(.13, .3), -11)
    s.add(.14, knock("brass", 1.0, .8), -1).add(.18, knock("iron", 1.5, .7), -3)
    cross = lambda t: ease(t, 0, .16) * (1 - ease(t, .24, .36))
    s.add(.28, drift(.40, cross, .75, 180, 2200), -3).add(.28, drift(.40, cross, .1, 2500, 12000), -5)
    for i, step in enumerate((4, 3, 2, 1)):
        t = .30 + .075 * i
        s.add(t, sing(67 + 12 - 3 * step, .05, swell(.10, .03), -14), -9)
        s.add(t, sing(79 - 12 + 3 * step, .05, swell(.10, .03), -14), -9)
    return s.x


def sig_maelstrom():
    """砂の面に大きな渦が寝て回り、近い駒から順に砂を引き込む。"""
    s = Score(1.3)
    def whirl(low):
        spin = lambda t: .55 + .45 * np.sin(2 * np.pi * (2.2 + 3.4 * t) * t + low)
        return lambda t: ease(t, 0, .30) * (1 - ease(t, .60, .80)) * spin(t)
    s.add(0, drift(.85, whirl(0), 1.0, 130, 2600)).add(0, drift(.85, whirl(np.pi), .4, 1200, 10000), -5)
    d = .75
    wind = bandpass(RNG.standard_normal(n_of(d)), 140, 460) * whirl(0)(t_axis(d))
    return s.add(0, wind, -4).x


def sig_mirage():
    """らくだが揺らめきながら横切り、陽炎の波が盤面へ広がる。"""
    s = Score(1.3).add(0, gather(.14, .2), -11)
    haze = lambda t: ease(t, 0, .26) * (1 - ease(t, .34, .56)) * (.6 + .4 * np.sin(2 * np.pi * 7 * t))
    s.add(.08, drift(.60, haze, .3, 500, 9000), -2)
    for i, midi in enumerate((74, 75, 81)):
        s.add(.10 + .02 * i, sing(midi, .44, haze, -13), -3 - i)
    for i in range(3):
        s.add(.14 + .14 * i, drift(.10, lambda t: np.sin(np.pi * np.clip(t / .09, 0, 1)) ** 2, .8, 150, 1400), -7)
    return s.x


def sig_necropolis():
    """墓石がせり上がって震え、ひびが走って砂が噴き出す。"""
    s = Score(1.4).add(0, grate(.24, 1.0, 11)).add(.25, knock("stone", .50, 1.6, .6), -3)
    s.add(.28, grate(.20, .9, 34), -5)
    for i, t in enumerate((.30, .35, .38, .41)):
        s.add(t, knock("stone", 1.6 + .25 * i, .5, .2, 1.4), -7 + i)
    return s.add(.40, spout(.12, .9), -1).add(.40, boom(.4, 95, 52, .10, .01), -4).x


def sig_obelisk():
    """尖塔がせり上がって陽が昇り、頂から砂の光が放たれる。"""
    s = Score(1.4).add(0, grate(.14, .8), -4).add(.13, knock("stone", .9, 1.2, .4), -5)
    s.add(.12, sing(79, .20, swell(.30, .14), -12), -2).add(.12, sing(86, .20, swell(.30, .14), -14), -5)
    s.add(.14, knock("glass", note(91) / 1500, .9), -3)
    return s.add(.16, sweep(.22, .10, .1, 1800, 13000), -5).x


def sig_piper():
    """拍に合わせて笛の節が4音鳴り、音符が駒へ飛んでいく。"""
    s = Score(1.3).add(0, gather(.13, .15), -13)
    for t, midi, d in ((.08, 79, .09), (.20, 83, .09), (.32, 81, .08), (.42, 86, .16)):
        s.add(t, sing(midi, d, lambda t, d=d: ease(t, 0, .03) * (1 - ease(t, d * .5, d)), -20), 0)
        s.add(t, sweep(.12, .04, .05, 2000, 12000), -15)
    return s.x


def sig_tower():
    """砂の塔が立って投石の腕がきしみ、振り下ろされて、石が高く弧を描く。"""
    s = Score(1.4).add(0, grate(.20, .8), -5)
    for i in range(4):
        s.add(.21 + .022 * i, knock("wood", .9 + .10 * i, .35, .15), -10)
    s.add(.30, rush(.08, .4), -8).add(.38, knock("wood", .48, 1.5, .5)).add(.38, boom(.4, 150, 80, .05), -3)
    return s.add(.40, rush(.25, .6, 220, 5000), -4).x


def sig_zero_hour():
    """月が昇り、文字盤の針が速まりながら回って、零時で重なる。砂がすべて上へ昇る。"""
    s = Score(2.0).add(0, sing(62, .46, swell(.60, .34), -9), -7).add(.08, gather(.22, .4), -12)
    for i, t in enumerate(turning(.26, .52, 12, "in")[:-1]):
        s.add(t, knock("brass", 2.4 + .3 * (i % 2), .12, .15), -10 + .3 * i)
    s.add(.78, strike(1.4, brass(note(74), .8), .0010)).add(.78, boom(.6, 110, 62, .12, .003), -3)
    return s.add(.62, rush(.18, .7, 260, 11000), -4).x


# 名前, 目標の音量(dB), 部屋の響き。登場は、同時に鳴る据わる音より少し下に置く。重く落ちる登場は砂丘を揺らすぶん大きい。
LIGHT = (-21.5, 0.14)
HEAVY = (-17.5, 0.16)
EFFECT = (-19.0, 0.16)
HEAVY_LANDS = (sig_bastion, sig_carillon, sig_chronos, sig_colossus, sig_meteor, sig_wall)
EFFECTS = (
    sig_anchor, sig_clocktower, sig_grimoire, sig_janus, sig_maelstrom, sig_mirage, sig_necropolis,
    sig_obelisk, sig_piper, sig_tower, sig_zero_hour,
)
SOUNDS = [
    (name, make, *(HEAVY if make in HEAVY_LANDS else EFFECT if make in EFFECTS else LIGHT))
    for name, make in sorted(globals().items())
    if name.startswith("sig_")
]
