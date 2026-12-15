// A damped wave equation on the horizontal plane of the tank. Heights, X, Z
// and cloud radius all use screen height as the unit of length.
const water = {
  drag: null,
  spray: [],
  echoes: [],
  dt: 1 / 120,
  allocate() {
    this.drag = null;
    this.spray.length = 0;
    this.echoes.length = 0;
    this.remaining = 0;
    this.amplitude = 0;
    this.pitch = Math.max(0.00375, (ratio + 0.15) / 720);
    this.width = Math.ceil((ratio + 0.15) / this.pitch);
    this.rows = Math.ceil(0.435 / this.pitch);
    const n = this.width * this.rows;
    this.h = new Float32Array(n);
    this.vel = new Float32Array(n);
    this.pixels = new Uint8Array(n * 4).fill(128);
    if (this.field) gl.deleteTexture(this.field);
    if (this.sky) gl.deleteTexture(this.sky);
    this.field = texture(4);
    gl.texImage2D(
      gl.TEXTURE_2D,
      0,
      gl.RGBA,
      this.width,
      this.rows,
      0,
      gl.RGBA,
      gl.UNSIGNED_BYTE,
      this.pixels,
    );
    this.sky = texture(3);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB8, W, Math.ceil(H * 0.5), 0, gl.RGB, gl.UNSIGNED_BYTE, null);
  },
  impact(x, z, size, strength, drops = false) {
    const { width, rows, pitch, vel } = this;
    const X = width * 0.5 + x / pitch - 0.5;
    const Z = (z + 0.078) / pitch - 0.5;
    const r = Math.max(1.7, size / pitch);
    const reach = r * 2.9;
    const amp = clamp(strength, -1.5, 1.5) * (reduce.matches ? 0.34 : 1);
    for (let j = max(1, Math.floor(Z - reach)); j <= min(rows - 2, Z + reach); j++) {
      for (let i = max(1, Math.floor(X - reach)); i <= min(width - 2, X + reach); i++) {
        const d = ((i - X) ** 2 + (j - Z) ** 2) / (r * r);
        const n = j * width + i;
        // A small central depression with an equal volume displaced to its rim.
        vel[n] -= amp * 0.0031 * (1 - d) * exp(-d);
      }
    }
    this.amplitude = 3.6;
    if (strength > 0.6 && !reduce.matches) {
      this.echoes.push({ x, z, size, at: clock + 0.114, strength: -strength * 0.51 });
    }
    if (drops && !reduce.matches) {
      this.spray.push({ x, at: clock, strength: clamp(abs(strength), 0.35, 1.22), size });
      if (this.spray.length > 7) this.spray.shift();
    }
  },
  touch(x, y, pointer) {
    const z = clamp((ridge(x) - y) * 7.4, 0.002, 0.163);
    this.drag = { x, z, pointer, at: clock };
    this.impact(x, z, 0.014, 1.14, z < 0.036);
  },
  pull(x, y) {
    const a = this.drag;
    const z = clamp((ridge(x) - y) * 7.4, 0.002, 0.202);
    const len = hypot(x - a.x, z - a.z);
    if (len < 0.006 || clock - a.at < 0.016) return;
    if (abs(y - ridge(x)) < 0.049) {
      const n = min(12, Math.ceil(len / 0.012));
      for (let i = 1; i <= n; i++) this.impact(mix(a.x, x, i / n), mix(a.z, z, i / n), 0.0095, 0.33);
    }
    a.x = x;
    a.z = z;
    a.at = clock;
  },
  contact(d, prevX, prevY, dt) {
    const level = ridge(d.x);
    const speed = (d.y - prevY) / max(dt, 0.008);
    const lower = level - 0.68 * d.r;
    if (!d.wet && d.y >= lower) {
      const u = clamp((lower - prevY) / max(0.00001, d.y - prevY));
      this.impact(mix(prevX, d.x, u), 0.008, 0.77 * d.r, 0.5 + min(0.87, abs(speed) * 1.45), true);
      d.wet = true;
      d.wake = d.x;
    } else if (d.wet && d.y < level - 1.01 * d.r) {
      this.impact(d.x, 0.005, 0.61 * d.r, -0.68);
      d.wet = false;
    } else if (d.wet && abs(level - d.y) < d.r && abs(d.wake - d.x) > 0.009) {
      this.impact(d.x, 0.008, 0.51 * d.r, 0.43);
      d.wake = d.x;
    }
  },
  step(dt) {
    for (const hit of this.echoes) {
      if (clock >= hit.at) this.impact(hit.x, hit.z, hit.size * 0.84, hit.strength);
    }
    this.echoes = this.echoes.filter((hit) => clock < hit.at);
    this.spray = this.spray.filter((s) => clock - s.at < 1.18);
    if (this.amplitude <= 0) return;
    this.amplitude = max(0, this.amplitude - dt);
    const { width: w, rows: h, pitch, vel: v, h: a, pixels: p } = this;
    const c = ((0.253 * this.dt) / pitch) ** 2;
    this.remaining += dt;
    while (this.remaining >= this.dt) {
      this.remaining -= this.dt;
      for (let j = 1; j < h - 1; j++) {
        const edgeZ = min(j, h - j - 1);
        for (let i = 1, n = j * w + 1; i < w - 1; i++, n++) {
          const lap = a[n - 1] + a[n + 1] + a[n - w] + a[n + w] - 4 * a[n];
          const drag = 0.985 - 0.03 * max(0, 9 - min(i, w - i - 1, edgeZ));
          v[n] = (v[n] + lap * c) * drag;
        }
      }
      for (let k = w; k < a.length - w; k++) a[k] += v[k];
    }
    for (let j = 1; j < h - 1; j++) {
      for (let i = 1, n = j * w + 1; i < w - 1; i++, n++) {
        const k = n * 4,
          s = min(1, this.amplitude * 2);
        p[k] = clamp(128.5 + a[n] * 5300 * s, 0, 255);
        p[k + 1] = clamp(128.5 + (((a[n + 1] - a[n - 1]) * 91) / pitch) * s, 0, 255);
        p[k + 2] = clamp(128.5 + (((a[n + w] - a[n - w]) * 91) / pitch) * s, 0, 255);
        p[k + 3] = clamp(128.5 + v[n] * 28000 * s, 0, 255);
      }
    }
    gl.activeTexture(gl.TEXTURE4);
    gl.bindTexture(gl.TEXTURE_2D, this.field);
    gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, p);
  },
  paint() {
    // Copy the live mountain, sky, moon and clouds before the animals are drawn.
    const h = Math.ceil(H * 0.5);
    gl.activeTexture(gl.TEXTURE3);
    gl.bindTexture(gl.TEXTURE_2D, this.sky);
    gl.copyTexSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 0, H - h, W, h);
    use('surface');
    quad(0, ridge(0) + 0.043, ratio * 0.5, 0.081);
  },
  particles(a) {
    for (const s of this.spray) {
      gl.uniform4f(a.burst, s.x, s.strength, -s.size, clock - s.at);
      gl.drawArrays(gl.POINTS, 0, 26);
    }
  },
};
