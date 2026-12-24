// 器・空と砂丘・砂の面を描く。ゲームの glass / skin / sky / front のシェーダーと HourglassSandLevels を
// WebGL2 へ書き直したもの(Architecture.md 10.21節)。元を直したら、ここも直して tools/wiki_sources.json を更新する。
import {css, formOf, paletteOf, tones} from "./data.js";

const rad = Math.PI / 180;
export const lerp = (a, b, t) => a + (b - a) * t;
export const clamp = (v, a, b) => Math.min(Math.max(v, a), b);

// ---- 砂の面(HourglassSandLevels と同じ式) ----
const RATES = 17;
const TURNS = [0, 6.5, 13, 19.5, 32, 46, 60, 75, 90, 105, 120, 134, 148, 160.5, 167, 173.5, 180];
function levelsOf(form) {
  if (!form.table) {
    const bytes = Uint8Array.from(atob(form.levels), (c) => c.charCodeAt(0));
    form.table = new Int16Array(bytes.buffer);
  }
  return form.table;
}
function rowLevel(form, row, rate) {
  const at = clamp(rate, 0, 1) * (RATES - 1), low = Math.min(Math.floor(at), RATES - 2), t = levelsOf(form);
  return lerp(t[row * RATES + low], t[row * RATES + low + 1], at - low) / 64;
}
function tableLevel(form, first, rate, turn) {
  const wrapped = ((turn + Math.PI) % (2 * Math.PI) + 2 * Math.PI) % (2 * Math.PI) - Math.PI;
  const degrees = Math.abs(wrapped / rad);
  let at = 0;
  while (at < TURNS.length - 2 && degrees > TURNS[at + 1]) at++;
  const between = clamp((degrees - TURNS[at]) / (TURNS[at + 1] - TURNS[at]), 0, 1);
  return lerp(rowLevel(form, first + at, rate), rowLevel(form, first + at + 1, rate), between);
}
function upperSand(form, rate, turn, flow) {
  const g = [Math.sin(turn), Math.cos(turn)];
  if (rate <= 0.001) return [...g, 1e5, 0];
  let level = tableLevel(form, 0, rate, turn);
  if (flow > 0) level += (rowLevel(form, TURNS.length * 2, rate) - rowLevel(form, 0, rate)) * flow;
  return [...g, level, -0.1 * flow];
}
function lowerSand(form, rate, turn, liquid) {
  const g = [Math.sin(turn), Math.cos(turn)];
  if (rate <= 0.001) return [...g, 1e5, 0];
  const still = clamp(1 - Math.abs(Math.sin(turn)) * 3, 0, 1);
  return [...g, tableLevel(form, TURNS.length, rate, turn), liquid ? 0 : lerp(0.52, 0.16, clamp(rate * 1.6, 0, 1)) * still];
}

// ---- シェーダー ----
const HASH = `
float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vnoise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
  return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float grain(vec2 p){return hash(floor(p))-0.5;}`;
const HEAD = `#version 300 es
precision highp float;precision highp int;in vec2 UV;out vec4 OUT;uniform float TIME;${HASH}`;
const VERTEX = `#version 300 es
in vec2 a;uniform vec4 rect;uniform vec4 view;uniform vec2 pivot;uniform float turn;out vec2 UV;
void main(){UV=a;vec2 d=rect.xy+a*rect.zw-pivot;float s=sin(turn),c=cos(turn);
  vec2 q=(pivot+vec2(d.x*c-d.y*s,d.x*s+d.y*c)-view.xy)/view.zw;gl_Position=vec4(q.x*2.0-1.0,1.0-q.y*2.0,0,1);}`;

const GLASS = `${HEAD}
uniform float widths[49];uniform vec2 neck;uniform float room;uniform vec4 box;
uniform vec3 sand;uniform vec3 sky;uniform vec3 deep;uniform int kind;uniform float flow;uniform vec4 upper;uniform vec4 lower;uniform float flash;
float wide(float y){float u=clamp(abs(y)/room,0.0,1.0)*48.0;int i=int(min(floor(u),47.0));return mix(widths[i],widths[i+1],u-float(i));}
float surface(vec2 p,vec4 s){float side=dot(p,vec2(-s.y,s.x));return dot(p,s.xy)-s.w*(sqrt(side*side+60.0)-7.7)-s.z;}
vec3 sandColor(vec2 p,float depth,float u,vec3 lit,vec3 mid,vec3 shade,float px){
  float cut=smoothstep(-0.04,0.04,u-0.24-0.10*sin(p.y*0.05));
  vec3 c=mix(mid,shade,cut);c=mix(c,shade,0.35*smoothstep(20.0,150.0,depth));
  float fine=smoothstep(2.2,0.8,px);
  if(kind==2){
    float wave=5.0+3.0*sin(p.x*0.09+TIME*2.0);
    c=mix(c,lit,0.55*smoothstep(1.2,0.0,abs(depth-wave-7.0)-2.0));
    vec2 cell=floor(p/26.0);float r=2.0+3.0*hash(cell+9.0);
    float d=abs(length(p-(cell+0.3+0.4*hash(cell))*26.0)-r);
    c=mix(c,lit,step(0.62,hash(cell+5.0))*smoothstep(1.6,0.4,d)*0.8);
  }else if(kind==3){
    vec2 g=p/21.0;vec2 gi=floor(g);float d1=9.0;float d2=9.0;vec2 nr=vec2(0.0);
    for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 o=gi+vec2(float(x),float(y));float d=length(g-o-vec2(hash(o),hash(o+7.7)));
      if(d<d1){d2=d1;d1=d;nr=o;}else if(d<d2){d2=d;}}
    float f=hash(nr+2.0);c=mix(f>0.66?lit:mid,shade,f<0.33?0.9:cut*0.4);c=mix(c,lit,0.7*smoothstep(0.09,0.03,d2-d1));
  }else if(kind==5){
    c=mix(c,deep,0.42);vec2 cell=floor(p/9.0);
    float d=length(p-(cell+0.2+0.6*vec2(hash(cell),hash(cell+3.0)))*9.0);
    c=mix(c,vec3(1.0,0.97,0.88),step(0.68,hash(cell+4.0))*smoothstep(1.9,0.5,d));
  }else{
    float size=kind==1?6.0:3.0;float n=hash(floor(p/size)+1.0);
    c=mix(c,n>0.5?lit:shade,(kind==1?0.55:0.20)*abs(n-0.5)*2.0*mix(0.45,1.0,fine));
    if(kind==4)c=mix(c,lit,0.40+0.12*sin(TIME*2.0));
  }
  return mix(c,lit,0.85*smoothstep(9.0,6.0,depth+3.0*u));
}
void main(){
  vec2 p=box.xy+UV*box.zw-neck;
  float px=max(length(vec2(dFdx(p.x),dFdy(p.x))),0.0001);
  float r=wide(p.y);float slope=(wide(abs(p.y)+2.0)-wide(abs(p.y)-2.0))/4.0;float n=sqrt(1.0+slope*slope);
  float d=max((abs(p.x)-r)/n,abs(p.y)-room);
  float cover=clamp(0.5-d/px,0.0,1.0);float ink=clamp(0.5-(d-5.0)/px,0.0,1.0);
  if(ink<=0.0)discard;
  vec3 lit=mix(sand,vec3(1.0,0.97,0.88),0.48);vec3 mid=sand;vec3 shade=mix(sand*sand,deep,0.22)*0.92;
  vec2 local=vec2(p.x/max(r,1.0),p.y/room);vec2 g=upper.xy;
  float u=local.x*g.y-local.y*g.x;float down=dot(local,g);float way=g.y<0.0?-1.0:1.0;
  vec3 c=mix(deep*1.05,mix(deep,sky,0.50),smoothstep(-0.2,1.0,u*0.7+down*0.25));float a=0.80;
  float inner=(abs(p.x)-r+7.0)/n;float in_cov=clamp(0.5-inner/px,0.0,1.0);
  float depth=p.y<0.0?surface(p,upper):surface(p,lower);
  float on=clamp(0.5+depth/px,0.0,1.0)*in_cov;
  c=mix(c,sandColor(p,depth,u,lit,mid,shade,px),on);a=mix(a,1.0,on);
  if(kind==4)c=mix(c,sand,(1.0-on)*0.45*exp(min(depth,0.0)/34.0));
  float run=flow*step(0.0,p.y+3.0)*step(depth,0.0)*min(step(0.3,hash(vec2(floor(p.y/5.0-TIME*60.0),3.0)))+step(p.y,40.0),1.0);
  c=mix(c,lit,run*clamp(0.5-(abs(p.x)-mix(3.4,1.8,p.y/room))/px,0.0,1.0));
  vec3 wall=mix(mix(sky,vec3(1.0),0.72),mix(sky,deep,0.25),smoothstep(-0.6,0.7,u));
  c=mix(wall,c,in_cov);a=mix(0.94,a,in_cov);
  float v=abs(p.y)/room;float across=p.x*way;bool top=p.y*way<0.0;float upright=smoothstep(0.0,0.6,abs(g.y));
  float bandy=smoothstep(0.27,0.31,v)*smoothstep(0.90,0.86,v);
  float band=clamp(0.5-(abs(across+r*0.66)-r*0.085)/px,0.0,1.0)*bandy*upright;
  float gap=1.0-clamp(0.5-(abs(v-(top?0.52:0.70))*room-4.0)/px,0.0,1.0);
  c=mix(c,vec3(1.0),band*gap*(top?0.62:0.42));
  float hair=clamp(0.5-(abs(across-r*0.80)-1.6)/px,0.0,1.0)*upright*smoothstep(0.42,0.48,v)*smoothstep(0.86,0.80,v);
  c=mix(c,vec3(1.0),hair*0.45);c=mix(c,vec3(1.0),flash);
  float alpha=max(ink*0.92,cover*a)*mix(1.0,a,cover);
  OUT=vec4(mix(deep*0.55,c,cover)*alpha,alpha);
}`;

const SKIN = `${HEAD}
uniform sampler2D tex;uniform sampler2D over_tex;uniform float over;uniform vec4 glass_at;uniform vec3 dust;uniform vec3 deep;
uniform float flash;uniform float crumble;uniform vec3 crumble_to;
void main(){
  vec4 t=texture(tex,UV);vec2 p=UV*vec2(440.0,560.0);vec3 c=t.rgb/max(t.a,0.004);
  float n=vnoise(p*0.028)*0.6+vnoise(p*0.09)*0.4;
  c*=0.93+0.14*n;c*=1.0+0.09*(hash(floor(p*0.8))-0.5);
  c=mix(c,c*1.10+0.02,smoothstep(0.55,0.0,UV.y));
  c=mix(c,mix(c*c,deep,0.25),0.42*smoothstep(0.60,1.0,UV.y));
  if(over>0.0){float sh=0.0;
    for(int i=0;i<5;i++){vec2 o=vec2(7.0+3.5*float(i),9.0+4.5*float(i))/vec2(440.0,560.0);sh+=texture(over_tex,UV-o).a*(1.0-float(i)*0.15);}
    vec2 q=(p-vec2(220.0,0.0)-glass_at.xy-vec2(16.0,14.0))/glass_at.zw;float gs=smoothstep(1.25,0.75,length(q*vec2(1.0,0.92)));
    c=mix(c,mix(c*c,deep,0.45),clamp(0.16*sh+0.30*gs,0.0,0.62));}
  float up=texture(tex,UV-vec2(0.0,(5.0+7.0*vnoise(vec2(p.x*0.05,3.0)))/560.0)).a;
  c=mix(c,dust,0.62*(1.0-smoothstep(0.1,0.6,up)));c=mix(c,vec3(1.0),flash);float a=t.a;
  if(crumble>0.0){float k=UV.y+0.16*(n-0.5)+0.05*hash(floor(p*0.4));float gone=crumble*1.25-0.1;
    c=mix(c,crumble_to,smoothstep(gone+0.16,gone+0.02,k));a*=step(gone,k);}
  OUT=vec4(c*a,a);
}`;

const SKY = `${HEAD}
uniform vec4 box;uniform vec3 skyTop,skyLow,haze,farLit,farShade,midLit,midShade,sandHi,sandLow,discColor;
uniform vec2 disc_at;uniform float disc_r,disc_fill,horizon,scale;uniform vec4 dune_a,dune_b,dune_c;
float duneY(float x,vec4 d){float dx=x-d.x;float s=dx<0.0?d.z:d.w;float a=abs(dx);
  return d.y+s*a*(1.0-0.28*smoothstep(0.0,620.0*scale,a))+5.0*scale*(vnoise(vec2(x*0.006/scale,d.x))-0.5);}
vec4 dune(vec2 p,vec4 d,vec3 lit,vec3 shade){float y=duneY(p.x,d);float t=p.y-d.y;
  float edge=d.x+t*0.95+26.0*scale*sin(t*0.026/scale+d.x)*smoothstep(0.0,60.0*scale,t);
  float side=smoothstep(-1.2,1.2+t*0.10,p.x-edge);float depth=clamp((p.y-y)/(150.0*scale),0.0,1.0);
  vec3 c=mix(mix(lit,mix(lit,shade,0.55),depth),mix(shade,mix(shade,lit,0.35),depth),side);
  return vec4(c*(1.0+0.045*grain(p)),smoothstep(-0.8,0.8,p.y-y));}
void main(){vec2 p=box.xy+UV*box.zw;
  vec3 c=mix(skyTop,skyLow,pow(clamp(p.y/horizon,0.0,1.0),1.55));
  float d=length(p-disc_at);
  if(disc_r>0.0){
    c=mix(c,haze,0.55*exp(-pow(d/(disc_r*2.1),2.0)));
    vec3 dc=mix(discColor,skyLow,0.72*smoothstep(-disc_r,disc_r,p.y-disc_at.y));
    if(disc_fill>=0.0){float lv=disc_at.y+disc_r*(1.0-2.0*disc_fill)+5.0*sin(p.x*0.03);
      vec3 full=mix(sandHi,sandLow,clamp((p.y-lv)/(disc_r*1.6),0.0,1.0))*(1.0+0.10*grain(p));
      dc=mix(discColor*0.92,full*0.86,smoothstep(-0.8,0.8,p.y-lv));}
    c=mix(c,dc,smoothstep(1.0,-1.0,d-disc_r));}
  c+=vec3(0.75)*step(0.9992,hash(floor(p/1.5)+13.0))*smoothstep(0.62,0.0,p.y/horizon)*step(disc_r+6.0,d);
  c+=(hash(p)-0.5)/160.0;
  vec4 a=dune(p,dune_a,farLit,farShade);c=mix(c,a.rgb,a.a);
  vec4 b=dune(p,dune_b,mix(farLit,midLit,0.45),mix(farShade,midShade,0.45));c=mix(c,b.rgb,b.a);
  vec4 e=dune(p,dune_c,midLit,midShade);OUT=vec4(mix(c,e.rgb,e.a),1.0);}`;

const FRONT = `${HEAD}
uniform vec4 box;uniform vec3 sandHi,sandMid,sandLow;uniform float front_y,bottom_y,scale,seed,spark;uniform vec3 drift[6];uniform vec2 crest[32];uniform int crest_n;
float fbm(vec2 p){float s=0.0;float a=0.5;for(int i=0;i<4;i++){s+=a*vnoise(p);p=p*2.03+17.1;a*=0.5;}return s;}
float ripple(vec2 p,float top){float persp=pow(max(p.y-top,0.0)/(200.0*scale)+0.10,0.62);
  float warp=2.6*vnoise(vec2(p.x*0.0052/scale,persp*2.6))+0.9*vnoise(vec2(p.x*0.021/scale,persp*7.0));
  float f=fract(persp*17.0+warp*1.5+p.x*0.0016/scale);float r=smoothstep(0.0,0.72,f)*(1.0-smoothstep(0.72,1.0,f));
  return (r-0.45)*smoothstep(0.10,0.75,fbm(vec2(p.x*0.0036/scale+9.0,persp*1.6)));}
float baseOf(float x){float b=crest[0].y;for(int i=0;i<crest_n-1;i++)if(x>=crest[i].x)b=mix(crest[i].y,crest[i+1].y,smoothstep(crest[i].x,crest[i+1].x,x));return b;}
float topOf(float x){float y=(crest_n>0?baseOf(x):front_y)+7.0*scale*(vnoise(vec2(x*0.0078/scale,4.0+seed))-0.5)*2.0+3.0*scale*(vnoise(vec2(x*0.031/scale,8.0+seed))-0.5);
  for(int i=0;i<6;i++)if(drift[i].z>0.0)y-=drift[i].y*pow(max(1.0-abs(x-drift[i].x)/drift[i].z,0.0),2.0);return y;}
void main(){vec2 p=box.xy+UV*box.zw;float top=topOf(p.x);vec2 q=p+vec2(seed*331.0,0.0);
  float t=clamp((p.y-front_y)/(bottom_y-front_y),0.0,1.0);
  vec3 c=mix(sandHi,sandMid,smoothstep(0.0,0.55,t));c=mix(c,sandLow,smoothstep(0.45,1.15,t));
  float roll=fbm(vec2(q.x*0.0030/scale,q.y*0.0085/scale)+3.0+seed);
  c=mix(c,sandLow,smoothstep(0.42,0.80,roll)*0.50);c=mix(c,sandHi,smoothstep(0.50,0.22,roll)*0.55);
  c*=1.0+0.085*ripple(q,front_y);c*=1.0+0.085*grain(p);c=mix(c,vec3(1.0),step(0.9972,hash(floor(p)+71.0))*spark);
  // 斜面の陰(ゲームには無い。並んだ頂を見分けるため)
  if(crest_n>0){float deep=max(p.y-top,0.0);float at=p.x-deep*0.42-10.0*sin(deep*0.035+seed)*smoothstep(0.0,40.0,deep);
    float fall=(baseOf(at+5.0)-baseOf(at-5.0))/10.0;float fade=exp(-deep/(170.0*scale));
    c=mix(c,sandLow*0.80,smoothstep(0.02,0.75,fall)*0.62*fade);c=mix(c,sandHi*1.04,smoothstep(0.02,0.9,-fall)*0.45*fade);}
  c=mix(c,vec3(1.0),0.22*smoothstep(7.0*scale,0.0,p.y-top));
  float a=smoothstep(-0.7,0.7,p.y-top);OUT=vec4(c*a,a);}`;

// ---- 描く道具 ----
// WebGL は1枚だけ開き、できた絵を各所の2Dの canvas へ写す(開ける数に上限があるため)
const glCanvas = document.createElement("canvas");
const gl = glCanvas.getContext("webgl2", {alpha: true, premultipliedAlpha: true, antialias: false, preserveDrawingBuffer: true});
const SOURCES = {sky: SKY, front: FRONT, skin: SKIN, glass: GLASS};
let programs = {};
/** 組み立てを頼むだけで、終わりは確かめない(確かめると、できるまで画面が止まる)。 */
function order(source) {
  const made = gl.createProgram(), shaders = [[gl.VERTEX_SHADER, VERTEX], [gl.FRAGMENT_SHADER, source]].map(([type, code]) => {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, code);
    gl.compileShader(shader);
    gl.attachShader(made, shader);
    return shader;
  });
  gl.bindAttribLocation(made, 0, "a");
  gl.linkProgram(made);
  return {made, shaders, uniforms: null};
}
function program(name) {
  const entry = programs[name], {made} = entry;
  if (entry.uniforms) return entry;
  if (!gl.getProgramParameter(made, gl.LINK_STATUS)) throw new Error([name, ...entry.shaders.map((shader) => gl.getShaderInfoLog(shader)), gl.getProgramInfoLog(made)].join(": "));
  entry.uniforms = {};
  for (let i = 0; i < gl.getProgramParameter(made, gl.ACTIVE_UNIFORMS); i++) {
    const info = gl.getActiveUniform(made, i);
    entry.uniforms[info.name.replace("[0]", "")] = [gl.getUniformLocation(made, info.name), info.type];
  }
  return entry;
}
function setUp() {
  programs = Object.fromEntries(Object.entries(SOURCES).map(([name, source]) => [name, order(source)]));
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([0, 0, 1, 0, 0, 1, 1, 1]), gl.STATIC_DRAW);
  gl.enableVertexAttribArray(0);
  gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
  gl.enable(gl.BLEND);
  gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
}
if (gl) {
  setUp();
  // スマホで裏へ回すと絵の道具が失われることがある。戻ったら作り直して、画面を描き直してもらう
  glCanvas.addEventListener("webglcontextlost", (event) => event.preventDefault());
  glCanvas.addEventListener("webglcontextrestored", () => { setUp(); textures.clear(); dispatchEvent(new Event("wiki-redraw")); });
}

function begin(width, height) {
  if (glCanvas.width !== width || glCanvas.height !== height) { glCanvas.width = width; glCanvas.height = height; }
  gl.viewport(0, 0, width, height);
  gl.clearColor(0, 0, 0, 0);
  gl.clear(gl.COLOR_BUFFER_BIT);
}
function paint(name, values) {
  const {made, uniforms} = program(name);
  gl.useProgram(made);
  let unit = 0;
  for (const [key, value] of Object.entries(values)) {
    const slot = uniforms[key];
    if (!slot) continue;
    const [at, type] = slot;
    if (type === gl.SAMPLER_2D) { gl.activeTexture(gl.TEXTURE0 + unit); gl.bindTexture(gl.TEXTURE_2D, value); gl.uniform1i(at, unit++); }
    else if (type === gl.INT) gl.uniform1i(at, value);
    else if (type === gl.FLOAT) Array.isArray(value) ? gl.uniform1fv(at, value) : gl.uniform1f(at, value);
    else if (type === gl.FLOAT_VEC2) gl.uniform2fv(at, value);
    else if (type === gl.FLOAT_VEC3) gl.uniform3fv(at, value.flat());
    else gl.uniform4fv(at, value);
  }
  gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
}

export function loadImage(url) {
  return new Promise((done, fail) => { const image = new Image(); image.onload = () => done(image); image.onerror = fail; image.src = url; });
}
export const svgUrl = (svg) => "data:image/svg+xml;charset=utf-8," + encodeURIComponent(svg);
/** 紋章(白い影)を1色で塗った絵のURL。 */
export const markUrl = (form, color) => svgUrl(form.mark.replaceAll("#fff", color));

const textures = new Map();
async function makeTexture(svg, step) {
  const image = await loadImage(svgUrl(svg)), canvas = document.createElement("canvas");
  canvas.width = 440 * step; canvas.height = 560 * step;
  canvas.getContext("2d").drawImage(image, 0, 0, canvas.width, canvas.height);
  const texture = gl.createTexture();
  gl.activeTexture(gl.TEXTURE0);
  gl.bindTexture(gl.TEXTURE_2D, texture);
  gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, canvas);
  gl.generateMipmap(gl.TEXTURE_2D);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
  return texture;
}
function layerTexture(card, form, layer, step) {
  const key = `${card.id}|${layer}|${step}`;
  if (!textures.has(key)) textures.set(key, makeTexture(form[layer], step));
  return textures.get(key);
}
/** ページを離れるときに、器の部品を手放す(全カードを見て回ると数百MBになるため)。 */
export function releaseTextures() {
  for (const made of textures.values()) made.then((texture) => gl.deleteTexture(texture));
  textures.clear();
}

export const FOOT = 540;
const SKIN_DEEP = [0.12, 0.06, 0.14];
const THUMB_RATIO = 222 / 290;

/** 1度だけ描いて、部品をすぐ手放す(図鑑の1枚)。 */
export async function drawOnce(card, canvas, height, state) {
  const own = [];
  (await vessel(card, canvas, height, {own}))(state);
  own.forEach((texture) => gl.deleteTexture(texture));
}

/** WebGL2 の無いブラウザの代わりの絵。砂は動かない。 */
async function flatVessel(card, canvas, height) {
  const image = await loadImage(`/art/${card.id}_thumb.webp`).catch(() => null), width = height * 440 / 560, side = width * 0.22;
  canvas.width = Math.round(width + side * 2); canvas.height = Math.round(height * 1.12);
  canvas.style.width = `${canvas.width}px`; canvas.style.height = `${canvas.height}px`;
  const g = canvas.getContext("2d");
  return ({crumble = 0}) => {
    g.clearRect(0, 0, canvas.width, canvas.height);
    g.globalAlpha = 1 - Math.min(crumble, 1);
    if (image) g.drawImage(image, side + (width - height * THUMB_RATIO) / 2, 0, height * THUMB_RATIO, height * FOOT / 560);
  };
}

/** 器1つを用意する。draw({health, attack, turn, flow, crumble, flash}) で canvas へ描く。 */
export async function vessel(card, canvas, height, {buried = true, feet = 0.62, own = null} = {}) {
  if (!gl) return flatVessel(card, canvas, height);
  const form = await formOf(card), ratio = Math.min(devicePixelRatio || 1, 2);
  const step = [0.5, 1, 2].find((s) => 560 * s >= height * ratio * 0.9) ?? 2;
  const [back, front] = await Promise.all(["back", "front"].map((layer) => (own ? makeTexture(form[layer], step) : layerTexture(card, form, layer, step))));
  own?.push(back, front);
  const p = paletteOf(card), width = height * 440 / 560, over = height * 0.12;
  // 器の幅の外へ影が伸びるぶん、横と下に余白を取る
  const side = width * 0.22;
  canvas.width = Math.round((width + side * 2) * ratio); canvas.height = Math.round((height + over) * ratio);
  canvas.style.width = `${width + side * 2}px`; canvas.style.height = `${height + over}px`;
  const g = canvas.getContext("2d"), w = Math.round(width * ratio), h = Math.round(height * ratio);
  const half = [120, form.room + 8], corner = [form.neck[0] - half[0], form.neck[1] - half[1]];
  const box = [corner[0], corner[1], half[0] * 2, half[1] * 2];
  const base = {view: [-220, 0, 440, 560], pivot: form.neck, turn: 0, rect: [-220, 0, 440, 560]};
  const skin = {...base, dust: p.sandHi, deep: SKIN_DEEP, crumble_to: p.sandMid};
  return (state) => {
    const {health, attack, turn = 0, flow = 0, crumble = 0, flash = 0} = state;
    const full = Math.max(card.total_sand, health + attack, 1), up = Math.max(health, 0) / full, low = Math.max(attack, 0) / full;
    begin(w, h);
    paint("skin", {...skin, tex: back, over_tex: front, over: 1, glass_at: [form.neck[0], form.neck[1], 96, form.room], crumble, flash});
    if (crumble <= 0) paint("glass", {...base, rect: box, box, turn, widths: form.widths, neck: form.neck, room: form.room, sand: card.sand,
      sky: tones.sky, deep: tones.deep, kind: card.kind, flow, flash, upper: upperSand(form, up, turn, flow), lower: lowerSand(form, low, turn, card.kind === 2), TIME: performance.now() / 1000 % 1000});
    paint("skin", {...skin, tex: front, over_tex: front, over: 0, glass_at: [0, 0, 1, 1], crumble, flash});
    g.setTransform(1, 0, 0, 1, 0, 0);
    g.globalCompositeOperation = "source-over";
    g.clearRect(0, 0, canvas.width, canvas.height);
    g.drawImage(glCanvas, Math.round(side * ratio), 0);
    g.scale(ratio, ratio);
    if (!buried) return;
    const x = side + width / 2, foot = height * FOOT / 560, spread = width * 0.5 * feet;
    // 裾は砂に埋まる
    g.globalCompositeOperation = "destination-out";
    g.beginPath(); g.moveTo(0, height + over);
    for (let i = 0; i <= 60; i++) {
      const u = i / 30 - 1, bump = height * 0.03 * (Math.exp(-(((u + 0.3) / 0.35) ** 2)) + 0.5 * Math.exp(-(((u - 0.4) / 0.25) ** 2)));
      g.lineTo(x + u * width * 0.62, foot - bump);
    }
    g.lineTo(canvas.width, foot); g.lineTo(canvas.width, height + over); g.fill();
    // 影は日と反対の右手前へ
    g.globalCompositeOperation = "destination-over";
    g.save(); g.translate(x + spread * 0.42, foot + over * 0.22); g.scale(spread * 1.25, over * 0.62);
    const shade = g.createRadialGradient(0, 0, 0, 0, 0, 1), dark = p.sandLow.map((v) => v * 0.55);
    for (const [at, a] of [[0, 0.62], [0.45, 0.4], [1, 0]]) shade.addColorStop(at, css(dark).replace(")", ` / ${a * (1 - crumble * 0.7)})`));
    g.fillStyle = shade; g.beginPath(); g.arc(0, 0, 1, 0, 7); g.fill(); g.restore();
    g.globalCompositeOperation = "source-over";
  };
}

/** 稜線の点の数(FRONT の crest)。 */
const CRESTS = 32;
/** 空・日・遠くの砂丘と、手前の砂。crest([x, y] の列)を渡すと、手前の砂の縁がその点を結ぶ稜線になる。 */
export function drawScene(canvas, width, height, p, pose) {
  if (!gl) { flatGround(canvas, width, height, p, pose); return; }
  const ratio = Math.min(devicePixelRatio || 1, 1.5), w = Math.round(width * ratio), h = Math.round(height * ratio);
  const box = [0, 0, width, height], base = {view: box, rect: box, pivot: [0, 0], turn: 0, box, scale: pose.scale ?? 1};
  begin(w, h);
  if (!pose.bare) paint("sky", {...base, ...p, disc_at: pose.disc, disc_r: pose.r, disc_fill: pose.fill ?? -1, horizon: pose.horizon, dune_a: pose.dunes[0], dune_b: pose.dunes[1], dune_c: pose.dunes[2]});
  for (const f of pose.fronts) {
    const drift = [...f.drift, ...Array(6 - f.drift.length).fill([0, 0, 0])], line = f.crest ?? [];
    paint("front", {...base, sandHi: f.cold ? p.coldHi : p.sandHi, sandMid: f.cold ? p.coldMid : p.sandMid, sandLow: f.cold ? p.coldLow : p.sandLow, front_y: f.top, bottom_y: f.bottom, seed: f.seed ?? 0, spark: f.cold ? 0.1 : 0.4, drift,
      crest: [...line.flat(), ...Array((CRESTS - line.length) * 2).fill(0)], crest_n: line.length});
  }
  canvas.width = w; canvas.height = h;
  canvas.getContext("2d").drawImage(glCanvas, 0, 0);
}
/** WebGL2 の無いブラウザの地面。色の面だけを置く。 */
function flatGround(canvas, width, height, p, {bare, horizon, disc, r, fronts}) {
  canvas.width = Math.round(width); canvas.height = Math.round(height);
  const g = canvas.getContext("2d");
  if (!bare) {
    const sky = g.createLinearGradient(0, 0, 0, horizon);
    sky.addColorStop(0, css(p.skyTop)); sky.addColorStop(1, css(p.skyLow));
    g.fillStyle = sky; g.fillRect(0, 0, width, height);
    if (r) { g.fillStyle = css(p.discColor); g.beginPath(); g.arc(disc[0], disc[1], r, 0, 7); g.fill(); }
  }
  for (const f of fronts) {
    g.fillStyle = css(f.cold ? p.coldMid : p.sandMid);
    if (!f.crest) { g.fillRect(0, f.top, width, height); continue; }
    g.beginPath(); g.moveTo(...f.crest[0]);
    f.crest.slice(1).forEach(([x, y], i) => { const [fromX, fromY] = f.crest[i], middle = (fromX + x) / 2; g.bezierCurveTo(middle, fromY, middle, y, x, y); });
    g.lineTo(width, height); g.lineTo(0, height); g.fill();
  }
}
/** 図鑑の地層1枚。上の縁は波打ち、前の層の上に重なる。 */
export function drawLayer(canvas, width, height, p, seed, lip) {
  if (!gl) { flatGround(canvas, width, height, p, {bare: true, fronts: [{top: lip}]}); return; }
  const ratio = height > 2000 ? 1 : Math.min(devicePixelRatio || 1, 1.25), box = [0, 0, width, height];
  begin(Math.round(width * ratio), Math.round(height * ratio));
  const at = (n) => ((seed * 97.3 + n * 41.7) % 100) / 100;
  const drift = [[width * at(1), lip * 0.5, width * 0.34], [width * at(2), lip * 0.4, width * 0.24]];
  paint("front", {view: box, rect: box, pivot: [0, 0], turn: 0, box, scale: 1, sandHi: p.sandHi, sandMid: p.sandMid, sandLow: p.sandLow, crest_n: 0, front_y: lip, bottom_y: height, seed, spark: 0.4, drift: [...drift, ...Array(4).fill([0, 0, 0])]});
  canvas.width = glCanvas.width; canvas.height = glCanvas.height;
  canvas.getContext("2d").drawImage(glCanvas, 0, 0);
}
/** 砂術の印を、砂に彫った跡として描く。 */
export function drawStamp(canvas, image, size, p) {
  const ratio = Math.min(devicePixelRatio || 1, 2), pad = size * 0.06;
  canvas.width = canvas.height = Math.round(size * ratio);
  canvas.style.width = canvas.style.height = `${size}px`;
  const tinted = (color) => {
    const c = document.createElement("canvas"); c.width = c.height = canvas.width;
    const g = c.getContext("2d"); g.drawImage(image, pad * ratio, pad * ratio, (size - pad * 2) * ratio, (size - pad * 2) * ratio);
    g.globalCompositeOperation = "source-in"; g.fillStyle = color; g.fillRect(0, 0, c.width, c.height); return c;
  };
  const g = canvas.getContext("2d"), o = Math.max(size * 0.012, 1) * ratio;
  g.drawImage(tinted(css(p.sandHi.map((v) => Math.min(v * 1.12, 1)))), o, o);
  g.drawImage(tinted(css(p.sandLow.map((v) => v * 0.5))), -o * 0.7, -o * 0.7);
  g.drawImage(tinted(css(p.sandLow.map((v) => v * 0.78))), 0, 0);
}
