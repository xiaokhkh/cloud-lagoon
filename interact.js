// Pull the cloud surface with the pointer until a small lobe separates.
function hit(x, y) {
  for (let i = clouds.length - 1; i >= 0; i--) {
    const c = clouds[i];
    sky(c);
    const px = ((x - c.cx) / c.s) * c.flip,
      py = (y - c.cy) / c.s,
      m = c.wind * 0.001 * c.flip;
    if (
      hypot((px - m - 0.005) / 0.193, (py - 0.024) / 0.082) < 1 ||
      hypot((px - m - 0.051) / 0.11, (py - 0.013) / 0.085) < 1 ||
      hypot((px - m - 0.131) / 0.087, (py - 0.037) / 0.056) < 1 ||
      hypot((px + 0.079 + 0.39 * m) / 0.117, (py + 0.011) / 0.086) < 1 ||
      hypot((px + 0.18 + 0.39 * m) / 0.106, (py - 0.004) / 0.049) < 1
    )
      return c;
  }
  return null;
}
function xy(e) {
  const b = canvas.getBoundingClientRect();
  return [(e.clientX - b.left - b.width / 2) / b.height, (e.clientY - b.top) / b.height];
}
function startPull(c, x, y, pointer, touch) {
  const ax = c.cx + clamp(x - c.cx, -0.213 * c.s, 0.19 * c.s);
  const ay = clamp(y, c.cy - 0.038 * c.s, c.cy + 0.055 * c.s);
  drag = {
    c,
    ax,
    ay,
    x: ax,
    y: ay,
    px: x,
    py: y,
    tx: ax,
    ty: ay,
    sx: x,
    sy: y,
    weight: 0,
    pinch: 0,
    r: 0.019 * c.s,
    pointer,
    touch,
    free: false,
    squash: 0,
  };
  canvas.style.cursor = 'grabbing';
}
function recoil(d) {
  elastic = { ...d, began: clock, dx: d.x - d.ax, dy: d.y - d.ay, w0: d.weight };
}
function target(d, x, y) {
  const { c, ax, ay, sx, sy } = d;
  d.px = x;
  d.py = y;
  if (!d.free) {
    let dy = y - sy,
      dx = x - sx;
    const bottom = c.cy + 0.141 * c.s;
    const distance = clamp((y - c.cy) / c.s, 0, 0.146);
    const f = smooth(0.023, 0.14, distance);
    d.tx = ax + clamp(dx * 0.85, -0.11 * c.s, 0.11 * c.s);
    d.tx = clamp(d.tx, c.cx - 0.29 * c.s, c.cx + 0.29 * c.s);
    d.ty = clamp(
      mix(ay + dy * 0.72, y - (d.touch ? 0.027 : 0.004) * c.s, f),
      c.cy - 0.076 * c.s,
      bottom,
    );
    d.pinch = smooth(0.083, 0.138, (d.ty - c.cy) / c.s);
    if (y < bottom + (d.touch ? 0.029 : 0.004) * c.s || dy < 0.048 * c.s) return;
    d.free = true;
    d.x = d.tx;
    d.y = d.ty;
    d.weight = 1;
    d.pinch = 1;
    recoil(d);
    d.broke = clock;
    d.r = 0.019 * c.s;
  }
  const offset = d.touch ? mix(0.031, 0.093, smooth(0.417, 0.653, y)) : 0.014;
  const raw = y - offset;
  const horizon = ridge(x);
  const growth = smooth(0.53, 0.694, raw);
  const far = 0.018 + 0.007 * Math.sin(smooth(0.397, 0.527, raw) * PI);
  d.tr = S * mix(far, 0.031 + smooth(0.636, 0.73, raw) * 0.029, growth);
  d.tr = max(0.016, d.tr);
  const edge = ratio / 2 - d.tr * 0.91;
  d.tx = clamp(x, -edge, edge);
  d.ty = clamp(raw - 0.046 * smooth(0.645, 0.74, raw), c.cy + 0.011 * c.s, 0.681);
  if (night) {
    const ground = smooth(0.545, 0.751, raw);
    d.tr = S * mix(far, 0.051, ground);
    d.ty = clamp(raw - 0.062 * ground, c.cy + 0.015, 0.681);
    d.tx = clamp(x, -ratio * 0.5 + 1.14 * d.tr, ratio * 0.5 - 1.14 * d.tr);
  } else if (d.touch && y - horizon < 0.1) d.ty = max(d.ty, min(y - 0.036, horizon - 0.027));
}
function updateDrag(dt) {
  if (elastic) {
    const e = elastic,
      s = clock - e.began;
    const k = exp(-11 * s) * cos(16 * s);
    e.x = e.ax + e.dx * k;
    e.y = e.ay + e.dy * k;
    e.weight = e.w0 * (1 - smooth(0.018, 0.34, s));
    e.pinch *= exp(-dt * 13);
    if (s > 0.35) elastic = null;
  }
  if (!drag) return;
  const d = drag;
  d.weight = damp(d.weight, 1, 21, dt);
  const prevY = d.y,
    prevX = d.x;
  if (d.free) {
    d.r = damp(d.r, d.tr, 17, dt);
    d.x = damp(d.x, d.tx, 19.5, dt);
    d.y = damp(d.y, d.ty, 18.5, dt);
    if (night) water.contact(d, prevX, prevY, dt);
    let s = clock - d.broke;
    let speed = abs(d.y - prevY) / dt;
    d.squash = -0.155 * exp(-8 * s) * cos(23 * s) - 0.077 * clamp(speed * 0.9) + 0.011 * sin(8 * s);
  } else {
    d.x = damp(d.x, d.tx, 33, dt);
    d.y = damp(d.y, d.ty, 30, dt);
  }
}
function finish(cancel = false) {
  const d = drag;
  if (!d) return;
  drag = null;
  canvas.style.cursor = 'default';
  if (!d.free) {
    recoil(d);
    return;
  }
  if (cancel || d.py < d.c.cy + 0.137 * d.c.s) {
    d.x = clamp(d.x, d.ax - 0.08, d.ax + 0.08);
    d.y = clamp(d.y, d.ay - 0.06, d.ay + 0.084);
    recoil(d);
    return;
  }
  // A quick slide and release can fit between two animation frames.
  const r = mix(d.r, d.tr, 0.86);
  const y = night
    ? clamp(d.ty + 0.03, ridge(d.tx) + 0.043, 0.711)
    : clamp(d.ty + 0.032 + 0.009 * clamp((d.ty - 0.48) / 0.12), ridge(d.tx) + 0.01, 0.723);
  const size = night ? r * 0.688 : r * mix(0.885, 0.987, smooth(0.61, 0.69, d.ty));
  const x = clamp(d.tx, -ratio / 2 + size * 1.16, ratio / 2 - size * 1.16);
  let face = x > 0.34 * ratio ? -1 : x < -0.34 * ratio ? 1 : serial % 2 === 0 ? 1 : -1;
  const l = animalAt(x, y, size, face > 0 ? 0.29 : PI - 0.31, serial++, false);
  if (night) {
    l.dir = face;
    l.lane = y;
    if (!d.wet) {
      l.dry = true;
      if (d.ty >= ridge(x) - r * 0.65) {
        water.impact(x, 0.008, 0.78 * min(r, 0.028), 1.15, true);
        l.dry = false;
      }
    }
  }
  l.fromX = mix(d.x, d.tx, 0.73);
  l.fromY = mix(d.y, d.ty, 0.74);
  l.fromR = r;
  l.timer = (night ? 3.6 : 1.36) + rand(l.id) * 2.25;
  // Give new arrivals room when several share the same patch.
  for (const n of flock) {
    if (n === l || night) continue;
    if (hypot(n.x - l.x, 1.6 * (n.y - l.y)) < (l.r + n.r) * 0.97) {
      n.dir = n.x < l.x ? -1 : 1;
      n.timer = 0.6;
      n.speed = 0;
      l.dir = -n.dir;
      l.timer = 0.09;
    }
  }
  const active = flock.filter((n) => !n.remove);
  if (active.length > 44) active.sort((a, b) => a.birth - b.birth)[0].remove = true;
}
canvas.addEventListener('pointerdown', (e) => {
  if (drag || !e.isPrimary || e.button !== 0) return;
  const [x, y] = xy(e),
    c = hit(x, y);
  if (onOrb(x, y)) {
    e.preventDefault();
    changeScene();
    return;
  }
  if (!c && night && abs(y - ridge(x)) < 0.032) {
    e.preventDefault();
    canvas.setPointerCapture(e.pointerId);
    water.touch(x, y, e.pointerId);
    return;
  }
  if (!c) return;
  e.preventDefault();
  canvas.setPointerCapture(e.pointerId);
  startPull(c, x, y, e.pointerId, e.pointerType === 'touch');
});
canvas.addEventListener('pointermove', (e) => {
  const [x, y] = xy(e);
  if (water.drag?.pointer === e.pointerId) water.pull(x, y);
  else if (drag && e.pointerId === drag.pointer) target(drag, x, y);
  else if (!drag && e.pointerType === 'mouse')
    canvas.style.cursor = onOrb(x, y)
      ? 'pointer'
      : hit(x, y)
        ? 'grab'
        : night && abs(y - ridge(x)) < 0.032
          ? 'pointer'
          : 'default';
});
canvas.addEventListener('pointerup', (e) => {
  if (water.drag?.pointer === e.pointerId) water.drag = null;
  if (!drag || drag.pointer !== e.pointerId) return;
  const [x, y] = xy(e);
  target(drag, x, y);
  finish();
  if (canvas.hasPointerCapture(e.pointerId)) canvas.releasePointerCapture(e.pointerId);
  if (e.pointerType === 'mouse')
    canvas.style.cursor = onOrb(x, y) ? 'pointer' : hit(x, y) ? 'grab' : 'default';
});
for (const event of ['lostpointercapture', 'pointercancel']) {
  canvas.addEventListener(event, (e) => {
    if (water.drag?.pointer === e.pointerId) water.drag = null;
    if (drag && e.pointerId === drag.pointer) finish(true);
  });
}
window.addEventListener('blur', () => {
  water.drag = null;
  finish(true);
});
canvas.addEventListener('contextmenu', (e) => e.preventDefault());
window.addEventListener('keydown', (e) => {
  if (e.metaKey || e.altKey || e.ctrlKey) return;
  if (e.code === 'KeyN' && !e.repeat) {
    changeScene();
    return;
  }
  if (e.key === 'Escape') {
    finish(true);
    return;
  }
  if (e.code === 'Space' || e.key === 'Enter') {
    e.preventDefault();
    if (e.repeat) return;
    if (!drag && clouds.length) {
      let c = clouds.at(-1);
      startPull(c, c.cx, c.cy, -1, false);
      target(drag, 0, 0.616);
    } else if (drag?.pointer === -1) finish();
  } else if (drag?.pointer === -1 && e.key.startsWith('Arrow')) {
    e.preventDefault();
    let dx = (e.key === 'ArrowRight') - (e.key === 'ArrowLeft');
    let dy = (e.key === 'ArrowDown') - (e.key === 'ArrowUp');
    target(
      drag,
      clamp(drag.px + dx * 0.018, -ratio / 2 + 0.02, ratio / 2 - 0.02),
      clamp(drag.py + dy * 0.012, 0.42, 0.76),
    );
  }
});
