/**
 * 共有の画像の空・日・砂丘(Architecture.md 10.21節)。
 * Cloud Functions では WebGL が使えないため、`wiki/js/engine.js` の SKY・FRONT と同じ式を1画素ずつ計算する。
 * 数字と名前はシェーダーに合わせてある。
 */

const {createCanvas} = require("@napi-rs/canvas");

const mix = (a, b, t) => a + (b - a) * t;
const clamp = (x, low, high) => (x < low ? low : x > high ? high : x);
const smoothstep = (a, b, x) => {
  const t = clamp((x - a) / (b - a), 0, 1);
  return t * t * (3 - 2 * t);
};

function hash(x, y) {
  let a = x * 0.1031, b = y * 0.1031;
  a -= Math.floor(a);
  b -= Math.floor(b);
  const c = a, d = a * (b + 33.33) + b * (c + 33.33) + c * (a + 33.33);
  const v = (a + b + 2 * d) * (c + d);
  return v - Math.floor(v);
}

// 乱れの格子。同じ点を何十回も引くので、先に並べておく。
const LATTICE = 512;
const lattice = new Float32Array(LATTICE * LATTICE);
for (let y = 0; y < LATTICE; y++) for (let x = 0; x < LATTICE; x++) lattice[y * LATTICE + x] = hash(x, y);

/** 格子の内側(0 以上 LATTICE - 1 未満)だけを引ける。 */
function noise(x, y) {
  const ix = Math.floor(x), iy = Math.floor(y), at = iy * LATTICE + ix;
  let fx = x - ix, fy = y - iy;
  fx = fx * fx * (3 - 2 * fx);
  fy = fy * fy * (3 - 2 * fy);
  const top = lattice[at] + (lattice[at + 1] - lattice[at]) * fx;
  const low = lattice[at + LATTICE] + (lattice[at + LATTICE + 1] - lattice[at + LATTICE]) * fx;
  return top + (low - top) * fy;
}

/** 格子の外も引ける。列ごとに1度だけ使う。 */
function wideNoise(x, y) {
  const ix = Math.floor(x), iy = Math.floor(y);
  const fx = smoothstep(0, 1, x - ix), fy = smoothstep(0, 1, y - iy);
  return mix(mix(hash(ix, iy), hash(ix + 1, iy), fx), mix(hash(ix, iy + 1), hash(ix + 1, iy + 1), fx), fy);
}

function fbm(x, y) {
  let sum = 0, share = 0.5;
  for (let i = 0; i < 4; i++) {
    sum += share * noise(x, y);
    x = x * 2.03 + 17.1;
    y = y * 2.03 + 17.1;
    share *= 0.5;
  }
  return sum;
}

const blend = (a, b, t) => [mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t)];

/** crest([x, y] の列)を結ぶ稜線の、x での高さ。 */
function ridgeAt(crest, x) {
  let y = crest[0][1];
  for (let i = 0; i < crest.length - 1 && x >= crest[i][0]; i++) {
    y = mix(crest[i][1], crest[i + 1][1], smoothstep(crest[i][0], crest[i + 1][0], x));
  }
  return y;
}

const SEED = 2;
const SPARK = 0.4;
const SLOPE_REACH = 700;

/** 手前の砂の縁(稜線に細かい揺れを足したもの)。 */
const sandTop = (crest, x) => ridgeAt(crest, x) + 14 * (wideNoise(x * 0.0078, 4 + SEED) - 0.5) + 3 * (wideNoise(x * 0.031, 8 + SEED) - 0.5);

function duneColumn(dune, x) {
  const dx = x - dune[0], away = Math.abs(dx);
  return dune[1] + (dx < 0 ? dune[2] : dune[3]) * away * (1 - 0.28 * smoothstep(0, 620, away)) + 5 * (wideNoise(x * 0.006, dune[0]) - 0.5);
}

/** 遠くの砂丘1つを、色 c の上に重ねる。 */
function overDune(c, x, y, dune, top, lit, shade) {
  const cover = smoothstep(-0.8, 0.8, y - top);
  if (cover === 0) return;
  const t = y - dune[1], edge = dune[0] + t * 0.95 + 26 * Math.sin(t * 0.026 + dune[0]) * smoothstep(0, 60, t);
  // 頂より上では幅が裏返るので、シェーダーと同じく段にする
  const width = 1.2 + t * 0.1;
  const side = width > -1.2 ? smoothstep(-1.2, width, x - edge) : Number(x > edge);
  const depth = clamp((y - top) / 150, 0, 1), rough = 1 + 0.045 * (hash(Math.floor(x), Math.floor(y)) - 0.5);
  for (let i = 0; i < 3; i++) {
    const near = mix(lit[i], mix(lit[i], shade[i], 0.55), depth), far = mix(shade[i], mix(shade[i], lit[i], 0.35), depth);
    c[i] = mix(c[i], mix(near, far, side) * rough, cover);
  }
}

function skyRow(p, pose, y) {
  const {disc, r, horizon} = pose;
  return {
    base: blend(p.sky_top, p.sky_low, clamp(y / horizon, 0, 1) ** 1.55),
    disc: blend(p.disc_color, p.sky_low, 0.72 * smoothstep(-r, r, y - disc[1])),
    stars: 0.75 * smoothstep(0.62, 0, y / horizon),
  };
}

function skyPixel(c, x, y, row, p, pose) {
  const {disc, r} = pose, d = Math.hypot(x - disc[0], y - disc[1]);
  const glow = 0.55 * Math.exp(-((d / (r * 2.1)) ** 2)), inside = 1 - smoothstep(-1, 1, d - r);
  const star = d >= r + 6 && hash(Math.floor(x / 1.5) + 13, Math.floor(y / 1.5) + 13) >= 0.9992 ? row.stars : 0;
  const dither = (hash(x, y) - 0.5) / 160;
  for (let i = 0; i < 3; i++) c[i] = mix(mix(row.base[i], p.haze[i], glow), row.disc[i], inside) + star + dither;
}

function sandPixel(c, x, y, top, front, p, slope) {
  const deep = Math.max(y - top, 0), qx = x + SEED * 331;
  const persp = (Math.max(y - front.y, 0) / 200 + 0.1) ** 0.62, t = clamp((y - front.y) / (front.bottom - front.y), 0, 1);
  const warp = 2.6 * noise(qx * 0.0052, persp * 2.6) + 0.9 * noise(qx * 0.021, persp * 7);
  let wave = persp * 17 + warp * 1.5 + qx * 0.0016;
  wave -= Math.floor(wave);
  const ripple = (smoothstep(0, 0.72, wave) * (1 - smoothstep(0.72, 1, wave)) - 0.45) * smoothstep(0.1, 0.75, fbm(qx * 0.0036 + 9, persp * 1.6));
  const roll = fbm(qx * 0.003 + 3 + SEED, y * 0.0085 + 3 + SEED);
  const down = smoothstep(0, 0.55, t), under = smoothstep(0.45, 1.15, t);
  const shade = smoothstep(0.42, 0.8, roll) * 0.5, shine = (1 - smoothstep(0.22, 0.5, roll)) * 0.55;
  const px = Math.floor(x), py = Math.floor(y);
  const rough = (1 + 0.085 * ripple) * (1 + 0.085 * (hash(px, py) - 0.5)), spark = hash(px + 71, py + 71) >= 0.9972 ? SPARK : 0;
  const fall = slope(x - deep * 0.42 - 10 * Math.sin(deep * 0.035 + SEED) * smoothstep(0, 40, deep)), fade = Math.exp(-deep / 170);
  const dark = smoothstep(0.02, 0.75, fall) * 0.62 * fade, bright = smoothstep(0.02, 0.9, -fall) * 0.45 * fade;
  const rim = 0.22 * (1 - smoothstep(0, 7, y - top)), cover = smoothstep(-0.7, 0.7, y - top);
  for (let i = 0; i < 3; i++) {
    const high = p.sand_hi[i], low = p.sand_low[i];
    let v = mix(mix(high, p.sand_mid[i], down), low, under);
    v = mix(mix(v, low, shade), high, shine) * rough;
    v = mix(mix(mix(v, 1, spark), low * 0.8, dark), high * 1.04, bright);
    c[i] = mix(c[i], mix(v, 1, rim), cover);
  }
}

/** 稜線の傾き。画素ごとに引くので、1px ごとに並べておく。 */
function slopeTable(crest, width) {
  const table = new Float32Array(width + SLOPE_REACH * 2);
  for (let i = 0; i < table.length; i++) table[i] = (ridgeAt(crest, i - SLOPE_REACH + 5) - ridgeAt(crest, i - SLOPE_REACH - 5)) / 10;
  return (x) => table[clamp(Math.round(x) + SLOPE_REACH, 0, table.length - 1)];
}

/**
 * @param {object} p 配色(share_canvas.js の paletteOf。0〜1 の [r, g, b])
 * @param {{disc: number[], r: number, horizon: number, dunes: number[][], crest: number[][]}} pose
 *   disc は日の中心、dunes は遠くの砂丘3つの [頂のx, 頂のy, 左の傾き, 右の傾き]、crest は手前の砂の稜線
 * @return {Canvas}
 */
function paintScene(width, height, p, pose) {
  const canvas = createCanvas(width, height), ctx = canvas.getContext("2d");
  const image = ctx.createImageData(width, height), out = image.data, {crest, dunes} = pose;
  const front = {y: Math.min(...crest.map(([, y]) => y)) + 40, bottom: height * 1.1}, slope = slopeTable(crest, width);
  const tops = Float32Array.from({length: width}, (_, x) => sandTop(crest, x + 0.5));
  const duneTops = dunes.map((dune) => Float32Array.from({length: width}, (_, x) => duneColumn(dune, x + 0.5)));
  const tones = [
    [p.far_lit, p.far_shade],
    [blend(p.far_lit, p.mid_lit, 0.45), blend(p.far_shade, p.mid_shade, 0.45)],
    [p.mid_lit, p.mid_shade],
  ];
  const c = [0, 0, 0];
  for (let py = 0, at = 0; py < height; py++) {
    const y = py + 0.5, row = skyRow(p, pose, y);
    for (let px = 0; px < width; px++, at += 4) {
      const x = px + 0.5, top = tops[px];
      if (y < top + 1) {
        skyPixel(c, x, y, row, p, pose);
        for (let i = 0; i < dunes.length; i++) overDune(c, x, y, dunes[i], duneTops[i][px], tones[i][0], tones[i][1]);
      }
      if (y > top - 1) sandPixel(c, x, y, top, front, p, slope);
      out[at] = c[0] * 255;
      out[at + 1] = c[1] * 255;
      out[at + 2] = c[2] * 255;
      out[at + 3] = 255;
    }
  }
  ctx.putImageData(image, 0, 0);
  return canvas;
}

module.exports = {paintScene, ridgeAt};
