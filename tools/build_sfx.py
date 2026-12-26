"""効果音をコードで合成し assets/sfx/ へ書き出す(GameDesign.md 9章)。

音は「砂」と「器」の2つだけから組む。砂は CC0 の録音(tools/sfx_sources/、出所は assets/CREDITS.md)を
drift() で量だけ変えて使い、器は vessel() が素材と上に残った砂の割合で鳴らし分ける。
部品は `sfx_parts.py`、カードの演出の音は `sfx_signatures.py`、対局と画面の音と書き出しがここ。
出力は 16bit / モノラルの WAV(部屋の響きも1本にして、乾いた音へ足す)。

音量は種類ごとの目標ラウドネス(finish() の第3引数)へ、モノラルにした後の音で揃える。乱数の種は音の名前から
決めるため、何度実行しても同じ音になり、1つを直しても他の音は変わらない。

    python tools/build_sfx.py [出力先] [名前の頭 ...]    # 名前を渡すと、その音だけ作り直す
"""
import os
import sys
from multiprocessing import Pool
import numpy as np
import soundfile as sf
from scipy import signal
import sfx_signatures
from sfx_parts import *

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")


def finish(name, make, target_db, wet, rate=SR):
    reseed(name)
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


# ---- 画面 ----

def ui_hover():
    """指先が砂に触れた数粒。"""
    return drift(0.16, lambda t: np.sin(np.pi * np.clip(t / .14, 0, 1)) ** 2, .05, 2500, 12000)


def ui_press():
    """板を押す「こと」。足元の砂が少し鳴る。"""
    x = strike(.3, wood(270, .035), .0018) + .5 * strike(.3, wood(520, .016), .0009)
    return layer(lowpass(x, 4200), drift(.2, lambda t: np.exp(-t / .03), .3), -10, .02)


def dig_brush():
    """開封の山を指で払う1掻き。続けて重ねても1つの流れに聞こえるよう、立ち上がりも終わりも丸くする。"""
    d = 0.22
    return drift(d, lambda t: np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5, .45, 500, 9000)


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
# WaitingVessel の SLIDE_SECONDS と同じ。
MEET_SLIDE = 0.46


def match_start():
    """相手が決まった。鉢が2つずつ呼び交わし、待っていた器が砂を滑って、向き合う場所へ着く。"""
    x = np.zeros(n_of(2.6))
    put(x, layer(bowls([67, 71], .07, 2.0, 1.0, .0025), boom(.6, 110, 55, .12, .003), -7), 0, .60)
    put(x, bowls([74, 79], .07, 1.9, 1.0, .003), .24, .55)
    d = MEET_SLIDE
    put(x, drift(d + .05, lambda t: np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5, .35, 300, 8000), 0, .22)
    return put(x, layer(boom(.3, 150, 84, .05, .003), splash(.3, .05, .4), -3), d, .34)


# CardMatchOpening と PackDig の、器が立ちきるまでの秒(STAND_SECONDS・VESSEL_SECONDS)。
STAND_SECONDS = 0.42


def stand():
    """日の前に、器が砂を割って立つ。勢いよく出て、最後に砂へ腰を下ろす。器の鳴りは、鳴らす側が重ねる。"""
    d = STAND_SECONDS
    x = np.zeros(n_of(1.0))
    env = lambda t: ease(t, 0, .06) * (1 - .8 * ease(t, .12, d)) * (1 - ease(t, d - .05, d + .05))
    put(x, drift(d + .1, env, .75, 220, 8500), 0, .50)
    return put(x, layer(boom(.5, 120, 66, .09, .003), splash(.4, .06, .55), -2), d, .55)


def face_off():
    """2つの器が向き合ったところで、低い一打。"""
    return layer(bowl(55, 2.1, 1.0, .003), boom(.9, 80, 36, .24, .002), -1)


def foe_seated():
    """ルームマッチの席に、相手の器(木)が降りて着く。重い一打のあと、「相手が決まった」音の呼びかけの半分だけが鳴る。"""
    landing = layer(place(2), knock("wood", .9, 1.2), -4)
    return layer(landing, bowls([67, 71], .07, 1.7, 1.0, .0025), -4, .12)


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
    bloom = layer(chord([62, 67, 71, 74, 79, 83], .055, 2.9, 2.5), boom(.9, 90, 44, .2, .003), -3)
    return put(x, bloom, RESULT_TEXT_AT, .76)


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
    put(x, chord([67, 71, 74, 79], .05, 2.4, 3.0), .02, .94)
    return x


def rank_step():
    """器が坂を1歩登る。砂を踏んで、底のガラスが小さく鳴る。"""
    x = layer(splash(.35, .045, .35), boom(.2, 190, 110, .03, .003), -7)
    return layer(x, knock("glass", .9, .35, .3, .6), -11, .004)


# ---- 開封とショップ ----
# ShopPackStage の SWAP_SECONDS と同じ。
PACK_SWAP = 0.36


def pack_pick():
    """選んだ弾の器が、砂の上を滑って日の前へ来る。"""
    d = PACK_SWAP
    x = drift(d + .06, lambda t: np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5, .35, 300, 8000)
    return layer(x, boom(.2, 160, 96, .03, .004), -5, d - .02)


# ShopExhibit の HOP_SECONDS と同じ。
GOODS_HOP = 0.22


def goods():
    """払った砂金が届いて、品が自分の物になる。小さく跳ねて、砂へ着く。"""
    x = np.zeros(n_of(1.2))
    for i, midi in enumerate((79, 86)):
        put(x, strike(.9, glass(note(midi), .22), .0006), .05 * i, .40)
    return put(x, layer(splash(.3, .04, .4), boom(.2, 170, 100, .03, .003), -4), GOODS_HOP, .85)


# PackDig の FALL_SECONDS と同じ。
PACK_FALL = 1.0


def pack_fall():
    """返した器の上の部屋から、砂が落ちきる。上が空くほど細く高くなり、最後のひとつまみで途切れる。"""
    d = PACK_FALL
    body = drift(d, lambda t: ease(t, 0, .12) * (1 - ease(t, .35, d * .95)), .45, 500, 7000)
    thin = drift(d, lambda t: ease(t, .1, d * .8) * (1 - ease(t, d - .05, d)), .05, 2200, 12000)
    return layer(body, thin, -1)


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


# PackDig の SWELL_SECONDS と同じ。
PILE_SWELL = 0.42


def pile_swell():
    """エピックの山がふくらむ。中から押された砂が低く鳴り、崩れる寸前に隙間の光が細く響く。"""
    d = PILE_SWELL
    push = lambda t: ease(t, 0, d) ** 1.4 * (1 - ease(t, d - .02, d + .05))
    x = layer(drift(d + .1, push, .85, 160, 4500), boom(d + .1, 70, 96, .5, .3), -6)
    light = lambda t: ease(t, .10, d) ** 2 * (1 - ease(t, d, d + .22))
    return layer(x, light(t_axis(.7)) * strike(.7, glass(note(81), 1.2) + glass(note(88), 1.0), .0012), -9)


# DigPile の RISE_SECONDS と同じ。
CARD_RISE = 0.42


def card_dig():
    """山が左右へ払われ、札が砂を割って出てくる。"""
    x = drift(.40, lambda t: ease(t, 0, .025) * np.exp(-np.clip(t - .05, 0, None) / .075), .4, 500, 10000)
    slide = drift(CARD_RISE, lambda t: ease(t, .04, .14) * (1 - ease(t, .16, CARD_RISE)), .1, 1800, 11000)
    return layer(x, slide, -6)


def card_stand():
    """掘り出した札が、砂の上に立つ「とっ」。"""
    return layer(strike(.12, wood(620, .016), .0010), splash(.16, .025, .15), -5)


def card_spark():
    """レア以上の札から、その色の砂粒が弾けて散る。"""
    x = np.zeros(n_of(1.0))
    for i, midi in enumerate((86, 91, 93, 98)):
        at(x, strike(.5, glass(note(midi), .10), .0003), .035 * i + RNG.uniform(0, .012), .9 - .17 * i)
    return layer(x, grains(.6, 11, 2800, 6200, .02, .038), -6)


# PackDig の FLIGHT_SECONDS と同じ。
DUST_FLIGHT = 0.7


def card_dust():
    """上限を超えた札が砂粒へ崩れ、弧を描いて残高へ飛び込む。"""
    d = DUST_FLIGHT
    x = np.zeros(n_of(1.1))
    put(x, drift(.4, lambda t: ease(t, 0, .02) * np.exp(-t / .07), .3, 700, 10000), 0, .42)
    put(x, drift(d, lambda t: ease(t, .05, d * .6) * (1 - ease(t, d * .7, d)), .05, 2000, 12000), 0, .30)
    return put(x, layer(grains(.35, 7, 3000, 6000, 0, .022), strike(.3, glass(note(91), .06), .0004), -4), d - .10, .34)


# DigLegend の DARK_SECONDS と同じ。
TIME_STOP = 0.22


def time_stop():
    """時が止まる。噴き上がった砂が宙で急に黙り、張りつめた響きだけが細く残る。"""
    x = np.zeros(n_of(1.0))
    burst = drift(TIME_STOP, lambda t: ease(t, 0, .02) * (1 - .35 * ease(t, .03, .2)) * (1 - ease(t, TIME_STOP - .012, TIME_STOP)), .7, 300, 10000)
    put(x, burst, 0, .62)
    put(x, layer(boom(.5, 120, 58, .08, .002), knock("stone", .7, .6, .3), -8), TIME_STOP, .55)
    held = material(note(93), GLASS[:2], [1, .4], .45, .55)
    return put(x, strike(.75, held, .0008), TIME_STOP, .30)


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
    return put(x, chord([67, 74, 78, 81, 86, 90], .045, 2.5, 2.5), .04, .80)


def coins():
    """砂金が数えられる。"""
    count = 8
    x = np.zeros(n_of(.9))
    for i in range(count):
        coin = strike(.25, brass(note(96 + (i % 3) * 2), .05), .0003, .3, (4000, 11000))
        at(x, coin, .055 * i, .6 + .4 * i / count)
    return layer(x, drift(.5, lambda t: np.sin(np.pi * np.clip(t / .46, 0, 1)), .1, 2500, 12000), -4)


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
    ("press_soft", ui_press, -30, 0.05),
    ("dig_brush", dig_brush, -28, 0.05),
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
    ("stand", stand, -22, 0.12),
    ("face_off", face_off, -19, 0.18),
    ("foe_seated", foe_seated, -19, 0.16),
    ("board_open", board_open, -16.5, 0.18),
    ("turn_order", turn_order, -24, 0.18),
    ("vessel_shatter", vessel_shatter, -15.5, 0.20),
    ("result_win", result_win, -16.9, 0.20),
    ("result_lose", result_lose, -20, 0.20),
    ("gold", coins, -25, 0.08),
    ("pack_open", pack_open, -18.5, 0.16),
    ("star", star, -25.0, 0.14),
    ("rank_fill", rank_fill, -24.0, 0.14),
    ("rank_up", rank_up, -18.3, 0.18),
    ("rank_step", rank_step, -22, 0.12),
    ("pack_pick", pack_pick, -26, 0.08),
    ("goods", goods, -22, 0.14),
    ("pack_fall", pack_fall, -27, 0.08),
    ("pile_swell", pile_swell, -22, 0.14),
    ("card_dig", card_dig, -25, 0.10),
    ("card_stand", card_stand, -23, 0.05),
    ("card_spark", card_spark, -28, 0.14),
    ("card_dust", card_dust, -26, 0.10),
    ("time_stop", time_stop, -20, 0.16),
    ("legend_rise", legend_rise, -22, 0.18),
    ("legend", legend, -18.1, 0.22),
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


SOUNDS += sfx_signatures.SOUNDS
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
