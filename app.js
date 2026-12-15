// 云屿 · 鱼缸与云牧场  ·  Everything needed to play is embedded below.
// A scene unit equals the height of the screen. The origin is at top centre.
const canvas = document.querySelector('canvas');
const gl = canvas.getContext('webgl2', {
  alpha: false,
  antialias: false,
  depth: false,
  stencil: false,
  powerPreference: 'low-power',
});
const files = ['@asset(meadow)', '@asset(wide)', '@asset(tank)', '@asset(sea)'];
const vertex = `@shader(vert)`;
const base = `@shader(common)`;
const sources = {
  fish: `@shader(fish)`,
  fade: `@shader(transition)`,
  surface: `@shader(waves)
@shader(surface)`,
  focus: `@shader(waves)
@shader(focus)`,
  scene: `@shader(ground)`,
  cloud: `@shader(clouds)`,
  mist: `@shader(blit)`,
  wool: `@shader(sheep)`,
};
const { sin, cos, PI, min, max, abs, exp, hypot, atan2, sqrt } = Math;
const clamp = (x, a = 0, b = 1) => min(max(x, a), b);
const mix = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, x) => {
  let u = clamp((x - a) / (b - a));
  return u * u * (3 - 2 * u);
};
const damp = (a, b, k, dt) => mix(a, b, 1 - exp(-dt * k));
const fract = (x) => x - Math.floor(x);
const rand = (x) => fract(sin(199 * x + 87.56) * 4598.5782);
const reduce = window.matchMedia('(prefers-reduced-motion: reduce)');
let moving = reduce.matches ? 0.22 : 1;
let ratio = 0,
  wide = false,
  W = 0,
  H = 0,
  S = 1,
  world = 0,
  clock = 0;
let curr = 0,
  programs = {},
  sheets = [],
  cloudRT = [],
  clouds = [],
  flock = [],
  drag = null,
  elastic = null,
  serial = 13;
let animalsRT,
  previous,
  sceneChange = false,
  fadeStart = -5;
let night = true;
const school = [],
  lambs = [];
function orbX() {
  return ratio * (wide ? 0.291 : 0.285);
}
function onOrb(x, y) {
  return hypot(x - orbX(), y - 0.104) < 0.051;
}
function changeScene() {
  if (!drag && clock - fadeStart > 0.69) sceneChange = true;
}
function switchScene() {
  gl.activeTexture(gl.TEXTURE2);
  gl.bindTexture(gl.TEXTURE_2D, previous);
  gl.copyTexSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 0, 0, W, H);
  night = !night;
  sceneChange = false;
  fadeStart = clock;
  flock = night ? school : lambs;
  document.title = night ? '云屿 · 月下鱼缸' : '云屿 · 晴日牧场';
  document.querySelector('meta[name=theme-color]').content = night ? '#050d29' : '#6688e6';
  canvas.setAttribute(
    'aria-label',
    (night
      ? '月下鱼缸。把云拖到水面上，变出金鱼。轻点或划过水面可拨出涟漪。点月亮回到牧场。'
      : '晴日牧场。把云拖到草地上，变出小羊。点太阳回到鱼缸。') +
      '按 N 切换。空格键抓取和放下，方向键移动。',
  );
  setupClouds();
}

function shader(type, code) {
  const sh = gl.createShader(type);
  gl.shaderSource(sh, code);
  gl.compileShader(sh);
  if (!gl.getShaderParameter(sh, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(sh));
  return sh;
}
function program(fragment, vsText = vertex, prelude = base) {
  const pg = gl.createProgram(),
    loc = {};
  const vs = shader(gl.VERTEX_SHADER, vsText),
    fs = shader(gl.FRAGMENT_SHADER, prelude + fragment);
  gl.attachShader(pg, vs);
  gl.attachShader(pg, fs);
  gl.linkProgram(pg);
  if (!gl.getProgramParameter(pg, gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(pg));
  gl.deleteShader(vs);
  gl.deleteShader(fs);
  gl.useProgram(pg);
  for (let i = 0; i < gl.getProgramParameter(pg, gl.ACTIVE_UNIFORMS); i++) {
    let name = gl.getActiveUniform(pg, i).name;
    loc[name] = gl.getUniformLocation(pg, name);
  }
  for (let [n, u] of [
    ['landscape', 0],
    ['volume', 1],
    ['mist', 2],
    ['above', 3],
    ['grid', 4],
  ])
    if (loc[n]) gl.uniform1i(loc[n], u);
  return { pg, loc };
}
function use(name) {
  const p = programs[name];
  gl.useProgram(p.pg);
  curr = p.loc;
  gl.uniform1f(curr.ratio, ratio);
  if (curr.extent) gl.uniform2f(curr.extent, water.pitch * water.width, water.pitch * water.rows);
  if (curr.touchBall) {
    const l = night ? (drag?.free ? drag : currentEntry()) : null;
    if (l) gl.uniform4f(curr.touchBall, l.x, l.y, l.r, l.squash || 0);
    else gl.uniform4f(curr.touchBall, 0, 0, 0, 0);
  }
  if (curr.orb) gl.uniform2f(curr.orb, orbX(), 0.104);
  if (curr.night) gl.uniform1f(curr.night, +night);
  if (curr.phaseTime)
    gl.uniform1f(curr.phaseTime, clamp((clock - fadeStart) / (reduce.matches ? 0.17 : 0.689)));
  if (curr.t) gl.uniform1f(curr.t, world);
  if (curr.motion) gl.uniform1f(curr.motion, moving);
  if (curr.wide) gl.uniform1f(curr.wide, +wide);
  if (curr.resolution) gl.uniform2f(curr.resolution, W, H);
  return curr;
}
function quad(x, y, rx, ry) {
  gl.uniform4f(curr.rect, x, y, rx, ry);
  gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
}
function texture(unit, target = gl.TEXTURE_2D, wrap = gl.CLAMP_TO_EDGE) {
  const tex = gl.createTexture();
  gl.activeTexture(gl.TEXTURE0 + unit);
  gl.bindTexture(target, tex);
  gl.texParameteri(target, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
  gl.texParameteri(target, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
  gl.texParameteri(target, gl.TEXTURE_WRAP_S, wrap);
  gl.texParameteri(target, gl.TEXTURE_WRAP_T, wrap);
  if (target === gl.TEXTURE_3D) gl.texParameteri(target, gl.TEXTURE_WRAP_R, wrap);
  return tex;
}
function graphics(imgs) {
  for (let key in sources) programs[key] = program(sources[key]);
  programs.veil = program(`@shader(veil)`, `@shader(rays)`, '');
  programs.grass = program(`@shader(stems)`, `@shader(grass)`, '');
  programs.bubbles = program(`@shader(water)`, `@shader(bubble)`, '');
  sheets = imgs.map((img) => {
    const tx = texture(0);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, img);
    gl.generateMipmap(gl.TEXTURE_2D);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
    return tx;
  });
  const v = new Uint8Array(64 ** 3);
  let n = 157862;
  for (let i = 0; i < v.length; i++) {
    n = (Math.imul(1664525, n) + 1013904223) >>> 0;
    v[i] = n >>> 24;
  }
  texture(1, gl.TEXTURE_3D, gl.REPEAT);
  gl.texImage3D(gl.TEXTURE_3D, 0, gl.R8, 64, 64, 64, 0, gl.RED, gl.UNSIGNED_BYTE, v);
  gl.disable(gl.DEPTH_TEST);
  gl.disable(gl.CULL_FACE);
  gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
}
function makeRT(width, height) {
  let tx = texture(2);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, width, height, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
  const frame = gl.createFramebuffer();
  gl.bindFramebuffer(gl.FRAMEBUFFER, frame);
  gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tx, 0);
  if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE)
    throw Error('Offscreen cloud texture failed');
  gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  return { tx, frame, width, height, stamp: -1 };
}
function ridge(x) {
  if (night) return wide ? 0.466 : 0.446;
  const k = x / max(ratio, wide ? 1.775 : 0.505) + 0.5;
  return wide ? 0.475 + 0.152 * k - 0.005 * cos(6.28 * k) : 0.479 + 0.052 * k + 0.005 * sin(k * 4.1);
}
function resize() {
  const box = canvas.getBoundingClientRect();
  if (box.height < 1 || box.width < 1) return;
  const dpi = min(
    devicePixelRatio || 1,
    3,
    1800 / max(box.width, box.height),
    sqrt(2350000 / (box.width * box.height)),
  );
  W = canvas.width = max(2, Math.round(box.width * dpi));
  H = canvas.height = max(2, Math.round(box.height * dpi));
  const old = ratio,
    wasWide = wide;
  ratio = W / H;
  wide = ratio > 0.715;
  S = clamp(ratio / 0.46, 0.82, 1);
  if (old > 0) {
    canvas.style.cursor = 'default';
    for (const l of school) {
      l.x *= ratio / old;
      if (!l.original) l.fromX *= ratio / old;
    }
    for (const l of lambs) {
      let a = l.x / max(old, wasWide ? 1.775 : 0.505) + 0.5;
      let prev = wasWide
        ? 0.475 + 0.152 * a - 0.005 * cos(6.28 * a)
        : 0.479 + 0.052 * a + 0.005 * sin(a * 4.1);
      l.x *= ratio / old;
      const v = l.x / max(ratio, wide ? 1.775 : 0.505) + 0.5;
      const next = wide
        ? 0.475 + 0.152 * v - 0.005 * cos(6.28 * v)
        : 0.479 + 0.052 * v + 0.005 * sin(v * 4.1);
      l.y = clamp(l.y + (next - prev) * (1 - smooth(0.04, 0.15, l.y - prev)), next - 0.003, 0.73);
      if (!l.original) {
        l.fromX *= ratio / old;
      }
    }
    drag = elastic = null;
  }
  if (previous) gl.deleteTexture(previous);
  previous = texture(2);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB8, W, H, 0, gl.RGB, gl.UNSIGNED_BYTE, null);
  if (animalsRT) {
    gl.deleteTexture(animalsRT.tx);
    gl.deleteFramebuffer(animalsRT.frame);
  }
  animalsRT = makeRT(W, H);
  water.allocate();
  fadeStart = -5;
  setupClouds();
}
function setupClouds() {
  elastic = null;
  drag = null;
  water.drag = null;
  gl.activeTexture(gl.TEXTURE0);
  gl.bindTexture(gl.TEXTURE_2D, sheets[+wide + (night ? 2 : 0)]);
  for (let o of cloudRT) {
    gl.deleteTexture(o.tx);
    gl.deleteFramebuffer(o.frame);
  }
  let m = wide ? min(1.082, ratio * 1.32) : S;
  clouds = [{ x: 0, y: night ? 0.237 : 0.254, s: m, flip: 1, alpha: 1, phase: 0 }];
  if (ratio > 0.42)
    clouds.unshift({
      x: 0.32 * m,
      y: night ? 0.275 : 0.303,
      s: 0.53 * m,
      flip: 1,
      alpha: 0.6,
      phase: 2.9,
    });
  if (wide) {
    clouds[0].x = ratio * 0.334;
    clouds[0].y = 0.213;
    clouds[0].s = 0.61;
    clouds[0].alpha = 0.79;
    clouds.unshift({ x: -ratio * 0.38, y: 0.28, s: 0.56, flip: -1, alpha: 0.74, phase: 1.78 });
  }
  cloudRT = clouds.map((c) => {
    const q = clamp(H * 0.7, 480, 815) * c.s;
    return makeRT(Math.ceil(q * 0.68), Math.ceil(q * 0.396));
  });
  gl.viewport(0, 0, W, H);
}
function sky(c) {
  let phase = c.phase + world * 0.106;
  c.cx = c.x + c.s * (0.012 * sin(phase * 0.57) + 0.006 * cos(phase * 0.92) - 0.006);
  c.cy = c.y + 0.0028 * sin(phase * 1.25) * c.s;
  c.wind = 19 * cos(phase * 0.87) - 23 * sin(phase * 0.72) - 3;
}
function renderSky() {
  gl.disable(gl.BLEND);
  const a = use('cloud');
  gl.uniform1f(a.off, 1);
  for (let i = 0; i < clouds.length; i++) {
    const c = clouds[i],
      rt = cloudRT[i];
    sky(c);
    const active =
      drag && !drag.free && drag.c === c ? drag : elastic && elastic.c === c ? elastic : null;
    if (!active && !rt.hot && clock - rt.stamp < (c.phase === 0 ? 1 / 27 : 1 / 16)) continue;
    rt.hot = !!active;
    rt.stamp = clock;
    gl.bindFramebuffer(gl.FRAMEBUFFER, rt.frame);
    gl.viewport(0, 0, rt.width, rt.height);
    gl.uniform4f(a.cloud, c.cx, c.cy, c.s, c.flip);
    gl.uniform1f(a.opacity, c.alpha);
    gl.uniform1f(a.wind, c.wind);
    if (active) {
      let { ax, ay, x, y, pinch, weight } = active;
      gl.uniform4f(a.grip, ax, ay, x, y);
      gl.uniform4f(a.arc, weight, pinch, 0, 0);
    } else {
      gl.uniform4f(a.grip, 0, 0, 0, 0);
      gl.uniform4f(a.arc, 0, 0, 0, 0);
    }
    quad(c.cx, c.cy + 0.056 * c.s, 0.34 * c.s, 0.198 * c.s);
  }
  gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  gl.viewport(0, 0, W, H);
}
function paintLandscape() {
  use('scene');
  quad(0, 0.5, ratio * 0.5, 0.5);
  gl.enable(gl.BLEND);
  use('mist');
  gl.activeTexture(gl.TEXTURE2);
  for (let i = 0; i < clouds.length; i++) {
    let c = clouds[i],
      rt = cloudRT[i];
    gl.bindTexture(gl.TEXTURE_2D, rt.tx);
    quad(c.cx, c.cy + 0.056 * c.s, 0.34 * c.s, 0.198 * c.s);
  }
}
function animalAt(x, y, r, yaw, id, original = true) {
  let l = {
    x,
    y,
    r,
    yaw,
    id,
    original,
    birth: clock,
    age: 0,
    speed: 0,
    limb: id * 0.83,
    dx: 0,
    turn: 0,
    timer: 2 + rand(id) * 5,
    alpha: 1,
  };
  l.dir = cos(yaw) > 0 ? 1 : -1;
  flock.push(l);
  return l;
}
function populate() {
  night = false;
  flock = lambs;
  summer();
  night = true;
  flock = school;
  // The small group at the crown, a pair in the hollow and the nearer left edge.
  const positions = wide
    ? [
        [0.091, 0.558, 0.014, 1],
        [0.166, 0.641, 0.019, 1],
        [0.299, 0.537, 0.01, -1],
        [0.354, 0.555, 0.012, 1],
        [0.463, 0.526, 0.01, 1],
        [0.487, 0.658, 0.018, -1],
        [0.58, 0.575, 0.012, -1],
        [0.603, 0.55, 0.009, 1],
        [0.666, 0.575, 0.011, -1],
        [0.595, 0.644, 0.02, -1],
        [0.821, 0.617, 0.016, -1],
        [0.903, 0.569, 0.013, 1],
        [0.26, 0.688, 0.025, 1],
      ]
    : [
        [0.332, 0.535, 0.0128, 1],
        [0.558, 0.511, 0.0106, -1],
        [0.659, 0.565, 0.0107, -1],
        [0.736, 0.538, 0.0094, 1],
        [0.887, 0.553, 0.0102, -1],
        [0.623, 0.641, 0.0172, -1],
        [0.442, 0.666, 0.0162, 1],
        [0.112, 0.677, 0.0168, 1],
        [0.018, 0.708, 0.023, -1],
      ];
  for (const [i, [u, y, r, d]] of positions.entries()) {
    if (wide && ratio < 1.16 && [2, 3, 7, 11].includes(i)) continue;
    const heading = [0.15, 0.75, 0.55, -0.21, 0.71, 0.24, 0.49, 0.79, 0.36, 0.23, 0.11, 0.26, 0.29][i];
    const l = animalAt((u - 0.5) * ratio, y, r * S, d > 0 ? heading : PI - heading, i + 21);
    l.lane = y;
    l.dir = d;
    l.timer = 3.3 + rand(i) * 7;
    l.pitch = 0.13 * sin(i * 4.7);
  }
}
function summer() {
  // screen-space measurements from the first unobstructed view
  const places = [
    [0.337, 0.533, 0.0173, 0.27],
    [0.52, 0.511, 0.014, -1.03],
    [0.667, 0.555, 0.0144, -1.07],
    [0.718, 0.536, 0.0126, 1.9],
    [0.896, 0.552, 0.0142, 2.57],
    [0.738, 0.628, 0.0255, 3.54],
    [0.11, 0.665, 0.021, 1.08],
    [-0.004, 0.672, 0.017, 3.14],
    [0.073, 0.707, 0.0355, 2.77],
  ];
  const w = wide ? min(0.92, ratio) : ratio;
  for (const [i, [u, y, r, a]] of places.entries()) {
    let x = (u - 0.5) * w;
    let ground = ridge(x);
    let h = wide ? ground + (y - (0.479 + 0.052 * u + 0.005 * sin(u * 4.1))) * 0.86 : y;
    let l = animalAt(x, h, r * S * 0.947, a, i + 1);
    if (i === 1) {
      l.timer = 0.1;
      l.dir = 1;
    }
    if (i === 5) {
      l.timer = 1;
      l.dir = -1;
    }
  }
  if (wide && ratio > 1.01) {
    for (const [i, [u, h, r, yaw]] of [
      [0.109, 0.041, 0.018, -2.8],
      [0.19, 0.089, 0.022, 0.25],
      [0.838, 0.046, 0.019, 2.7],
      [0.925, 0.028, 0.014, -1.6],
    ].entries()) {
      let x = (u - 0.5) * ratio;
      if (abs(x) > 0.46) animalAt(x, ridge(x) + h, r, yaw, 23 + i);
    }
  }
}
function updateFlock(dt) {
  for (let j = flock.length - 1; j >= 0; j--) {
    const l = flock[j],
      id = l.id;
    l.age = clock - l.birth;
    if (night && l.dry) {
      const f = smooth(0, 0.471, l.age);
      if (mix(l.fromY, l.y, f) + 0.005 * sin(f * PI) + 0.68 * l.fromR >= ridge(0)) {
        water.impact(mix(l.fromX, l.x, f), 0.008, l.fromR * 0.76, 0.93, true);
        l.dry = false;
      }
    }
    if (l.remove) {
      l.alpha -= dt * 0.64;
      if (l.alpha <= 0) {
        flock.splice(j, 1);
        continue;
      }
    }
    if (!l.original && l.age < (night ? 0.42 : 1.24)) continue;
    if (night) {
      swim(l, dt);
      continue;
    }
    let d = dt * moving;
    l.timer -= d;
    if (l.timer <= 0) {
      const wave = ++l.turn,
        k = id * 7 + wave;
      if (l.speed > 0.001) {
        l.speed = 0;
        l.timer = 1.15 + rand(k + 4) * 6.1;
      } else {
        if (rand(k) > 0.7) l.dir *= -1;
        if (l.x > 0.41 * ratio) l.dir = -1;
        if (l.x < -0.41 * ratio) l.dir = 1;
        l.speed = (0.16 + rand(k + 1) * 0.225) * l.r;
        l.timer = 1.8 + rand(k + 3) * 5.6;
        if (id === 2 && wave === 1) {
          l.speed = 0.008;
          l.timer = 6.5;
          l.dir = 1;
        }
        if (id === 6 && wave === 1) {
          l.speed = 0.004;
          l.timer = 5.5;
          l.dir = -1;
        }
        l.aim = (l.dir > 0 ? 0 : PI) + (rand(k + 2) - 0.55) * 1.75;
        for (let n of flock) {
          if (
            l !== n &&
            Math.sign(n.x - l.x) === l.dir &&
            hypot(n.x - l.x, 2.3 * (n.y - l.y)) < (l.r + n.r) * 1.4
          )
            l.speed = 0;
        }
      }
    }
    if (l.aim != null) {
      let a = l.aim - l.yaw;
      l.yaw += atan2(sin(a), cos(a)) * (1 - exp(-d * 2.6));
    }
    l.dx = damp(l.dx, l.speed, 4.1, d);
    l.limb += ((d * l.dx) / l.r) * 22;
    const ox = l.x;
    l.x += cos(l.yaw) * l.dx * d * (1 + 0.18 * sin(l.limb * 2));
    if (abs(l.x) > ratio * 0.519 && l.x * cos(l.yaw) > 0) {
      l.x = ox;
      l.timer = 0;
    }
    l.y += (ridge(l.x) - ridge(ox)) * (1 - smooth(0.04, 0.192, l.y - ridge(l.x)));
  }
}
function drawSheep(l, a) {
  let age = l.original ? 20 : l.age;
  const u = l.id;
  const dt = world + u * 7.28;
  let stride = clamp((l.dx / l.r) * 3.1);
  let nod = 0.896 + 0.075 * sin(3.35 * dt) + 0.044 * sin(7 * dt) + 0.04 * cos(dt * 1.4);
  let look = smooth(0.78, 0.975, sin(0.68 * dt + sin(0.35 * dt) * 0.53));
  let emergence = smooth(0.29, 0.97, age);
  let lift = 1 - smooth(1.29, 2.44, age);
  let graze = mix(nod, 0.02 + 0.055 * sin(dt * 2.9), max(look, lift, stride * 0.58));
  let r = l.r * (1 + 0.009 * sin(dt * 2.4) * emergence);
  let x = l.x,
    y = l.y - 0.019 * r * emergence * (sin(dt * 1.6) + stride * abs(sin(l.limb)) * 2.5);
  let squish = 0,
    place = 1;
  if (age < 1.16) {
    const f = clamp(age / 0.37);
    let fall = f * f * (1.42 - 0.42 * f);
    y = mix(l.fromY, l.y, fall);
    r = mix(l.fromR, l.r, smooth(0.15, 0.67, age));
    x = mix(l.fromX, l.x, smooth(0, 0.5, age));
    let hit = max(age - 0.36, 0);
    squish = 0.205 * exp(-6.6 * hit) * sin(16 * hit);
    place = smooth(0.1, 0.42, age);
  }
  drawVolume(a, x, y, r, l.y, l.yaw, graze, l.limb, u, emergence, squish, stride, place, l.alpha);
}
function drawVolume(a, x, y, r, z, yaw, nod, phase, id, born, squash, stride, place, alpha) {
  gl.uniform2f(a.centre, x, y);
  gl.uniform4f(a.animal, yaw, nod, phase, id);
  gl.uniform4f(a.drop, born, 1 - place, z, squash);
  gl.uniform4f(a.shape, r, 0, stride, place);
  gl.uniform1f(a.alpha, alpha);
  if (night) quad(x, y, r * 1.62, r * 1.54);
  else quad(x, y, r * (born > 0.995 ? 1.87 : 2.34), r * (born > 0.995 ? 1.18 : 2.28));
}
function grass(layer) {
  const a = use('grass');
  gl.uniform1f(a.layer, layer);
  const n = Math.floor((ratio + 0.15) * (night ? (layer ? 1670 : 950) : layer ? 2100 : 3800));
  gl.uniform1f(a.petals, 0);
  gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 12, n);
  gl.uniform1f(a.petals, 1);
  gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, n);
}

function currentEntry() {
  const l = school.find((s) => !s.original && s.age < 0.47 && s.fromY < 0.53);
  if (!l) return null;
  const f = smooth(0, 0.471, l.age);
  return { x: mix(l.fromX, l.x, f), y: mix(l.fromY, l.y, f) + 0.005 * sin(f * PI), r: l.fromR };
}
function swim(l, dt) {
  const d = dt * moving,
    r = l.r,
    edge = ratio * 0.5 - r * 1.55;
  l.timer -= d;
  if (l.timer < 0 || l.x * l.dir > edge) {
    l.dir = l.x * l.dir > edge || rand(l.turn + l.id * 3) > 0.23 ? -l.dir : l.dir;
    l.timer = 4.7 + rand(l.id + ++l.turn) * 9;
    l.lane = clamp(l.lane + 0.054 * (rand(l.id + l.turn + 3) - 0.5), 0.498, 0.705);
  }
  const p = l.id * 4.73 + world;
  const angle = 0.29 + 0.31 * sin(p * 0.79) + 0.11 * cos(p * 1.76);
  const next = l.dir > 0 ? angle : PI - angle;
  const effort = min(1, abs(l.yaw - next) * 0.77);
  l.yaw = damp(l.yaw, next, 2.45, d);
  let vertical = l.lane + 0.01 * sin(0.67 * p) + 0.006 * sin(p * 1.4);
  let speed = 0.43 + rand(l.id) * 0.415 + 0.285 * sin(p * 0.89) + 0.09 * cos(2.38 * p);
  if (!l.original) speed += 1.42 * bellAt(l.age - 1.18, 0.59);
  for (const n of school) {
    if (l === n || !n.lane) continue;
    let dx = n.x - l.x,
      dy = n.y - l.y;
    const room = l.r + n.r,
      near = exp(-((dx * dx * 0.23 + dy * dy) / (room * room)));
    if (dx * l.dir > 0) speed *= 1 - 0.53 * near;
    vertical -= Math.sign(dy || 1) * near * min(0.033, r * 1.4);
  }
  l.limb += d * (2.66 + speed * 1.87 + 2.1 * effort);
  l.dx = damp(l.dx, r * speed, 2.8, d);
  l.x = clamp(l.x + cos(l.yaw) * l.dx * d, -0.487 * ratio, 0.487 * ratio);
  let h = clamp(vertical, 0.484, 0.718);
  l.pitch = damp(l.pitch || 0, clamp((h - l.y) * 14, -0.31, 0.31) * cos(l.yaw), 3.1, d);
  l.y = damp(l.y, h, 1.42, d);
}
function drawFish(l, a) {
  const age = l.original ? 20 : l.age;
  const birth = smooth(0.23, 1, age);
  let { x, y, r } = l;
  let squash = 0;
  if (age < 1) {
    const f = smooth(0, 0.471, age);
    x = mix(l.fromX, x, f);
    y = mix(l.fromY, y, f) + 0.005 * sin(f * PI);
    r = mix(l.fromR, r, smooth(0.14, 0.91, age));
    squash = 0.143 * bellAt(age - 0.371, 0.121);
  }
  const theta = (l.pitch || 0) + 0.037 * sin(l.limb * 0.7) + 0.18 * sin((1 - birth) * PI) * cos(l.yaw);
  const rays = programs.veil.loc;
  if (birth > 0.063) {
    use('veil');
    gl.uniform2f(rays.centre, x, y);
    gl.uniform4f(rays.animal, l.yaw, theta, l.limb, l.id);
    gl.uniform4f(rays.shape, r, birth, l.alpha, squash);
    gl.drawArraysInstanced(gl.TRIANGLES, 0, 14 * 16 * 6, 6);
    use('fish');
  }
  drawVolume(a, x, y, r, y, l.yaw, theta, l.limb, l.id, birth, squash, 1, 1, l.alpha);
}
function bellAt(x, s) {
  return exp((-x * x) / (s * s));
}
function bubbles(foreground) {
  const a = use('bubbles');
  if (!foreground) {
    gl.uniform4f(a.burst, 0, 0, 0, 0);
    gl.drawArrays(gl.POINTS, 0, Math.floor(223 * ratio + 69));
    return;
  }
  water.particles(a);
  for (const l of school) {
    if (l.original || l.age < 0.17 || l.age > 1.6) continue;
    gl.uniform4f(a.burst, l.x, l.y, l.r, l.age - 0.17);
    gl.drawArrays(gl.POINTS, 0, 20);
  }
}
