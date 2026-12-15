let last;
function frame(now) {
  if (gl.isContextLost()) {
    last = 0;
    requestAnimationFrame(frame);
    return;
  }
  let dt = last ? clamp((now - last) / 1000, 0.0001, 0.065) : 0.016;
  last = now;
  clock += dt;
  world += dt * moving;
  updateDrag(dt);
  updateFlock(dt);
  renderSky();
  paintLandscape();
  if (night) {
    water.step(dt);
    water.paint();
    bubbles(false);
  }
  grass(0);
  gl.bindFramebuffer(gl.FRAMEBUFFER, animalsRT.frame);
  gl.clearColor(0, 0, 0, 0);
  gl.clear(gl.COLOR_BUFFER_BIT);
  let a = use(night ? 'fish' : 'wool');
  flock.sort((l, r) => l.y - r.y);
  for (const l of flock) night ? drawFish(l, a) : drawSheep(l, a);
  if (drag && drag.free)
    drawVolume(a, drag.x, drag.y, drag.r, drag.y, 0, 0, 0, serial, 0, drag.squash, 0, 0, 1);
  gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  gl.activeTexture(gl.TEXTURE2);
  gl.bindTexture(gl.TEXTURE_2D, animalsRT.tx);
  use('focus');
  quad(0, 0.5, ratio * 0.5, 0.5);
  if (night) bubbles(true);
  grass(1);
  if (sceneChange) switchScene();
  else if (clock - fadeStart < (reduce.matches ? 0.17 : 0.69)) {
    gl.activeTexture(gl.TEXTURE2);
    gl.bindTexture(gl.TEXTURE_2D, previous);
    use('fade');
    quad(0, 0.5, ratio * 0.5, 0.5);
  }
  requestAnimationFrame(frame);
}
async function main() {
  const imgs = await Promise.all(
    files.map((src) => {
      let img = new Image();
      img.src = src;
      return img.decode().then(() => img);
    }),
  );
  graphics(imgs);
  resize();
  populate();
  window.addEventListener('resize', resize);
  canvas.addEventListener('webglcontextlost', (e) => {
    e.preventDefault();
  });
  canvas.addEventListener('webglcontextrestored', () => {
    cloudRT = [];
    graphics(imgs);
    resize();
  });
  document.addEventListener('visibilitychange', () => {
    last = 0;
    water.drag = null;
    drag = null;
    elastic = null;
    canvas.style.cursor = 'default';
  });
  frame(performance.now());
}
function noGraphics() {
  const main = document.querySelector('main');
  main.style.background =
    'linear-gradient(#25457480,#152c40ad),url(' +
    files[innerWidth / innerHeight > 0.715 ? 3 : 2] +
    ') center / cover';
  main.style.cssText +=
    ';display:grid;place-items:center;font:16px system-ui;color:white;padding:2em;text-align:center';
  main.textContent = '请用支持 WebGL 2 的浏览器打开云屿，并开启图形加速。';
}
if (gl)
  main().catch((e) => {
    console.error(e);
    noGraphics();
  });
else noGraphics();
