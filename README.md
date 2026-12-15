# 云屿 · Cloud Lagoon

从云里揪下一小团，放进水里变成鱼，落到草坡上变成羊。

[下载单文件网页](https://github.com/xiaokhkh/cloud-lagoon/raw/refs/heads/main/index.html)　·　[观看 10 秒演示](docs/lagoon.mp4)　·　[阅读技术拆解](docs/technique.md)

![月下鱼缸，月光沿水面反射，鱼群从水草之间游过](docs/lagoon.jpg)

## 试一试

用支持 WebGL 2 的浏览器打开下载的 `index.html`。网页内嵌了纹理和程序，可以离线运行。手机竖屏和桌面横屏各有一套构图。

1. **揪云**　按住云缓缓下拉。轻拉松手，云会弹回。拉到小云团分离，再带它穿过水面，松手就能看见它长出鱼鳍。
2. **拨水**　点一下水面，观察波纹向两边扩散。沿水面划过，再把云团停在半浸没的位置，能看见水下部分发生偏折。
3. **切换场景**　点月亮进入晴日牧场，拖云到草里变出小羊。点太阳回到鱼缸。来回切换会保留动物，刷新网页重新开始。

键盘也能操作。按 `N` 切换场景，按空格抓取云团，用方向键移动，再按空格放下。按 `Esc` 取消。

![晴日牧场，羊群散落在草坡上](docs/meadow.jpg)

## 从源码运行

只想体验时，直接打开仓库根目录的 [index.html](index.html) 即可。修改源码后，在项目根目录执行以下命令。构建只用 Node.js 内置模块，无需安装依赖。

```sh
node build.cjs
```

| 想了解的效果 | 从这里读起 |
| --- | --- |
| 一帧如何绘制，日夜如何切换 | [end.js](end.js) · [app.js](app.js) · [transition.glsl](transition.glsl) |
| 云如何拉伸、分离和回弹 | [interact.js](interact.js) · [clouds.glsl](clouds.glsl) |
| 水波传播、倒影和入水折射 | [basin.js](basin.js) · [waves.glsl](waves.glsl) · [surface.glsl](surface.glsl) · [focus.glsl](focus.glsl) |
| 鱼身如何成形，尾鳍如何摆动 | [fish.glsl](fish.glsl) · [rays.glsl](rays.glsl) · [veil.glsl](veil.glsl) |
| 小羊、草叶和前景遮挡 | [sheep.glsl](sheep.glsl) · [grass.glsl](grass.glsl) · [stems.glsl](stems.glsl) |

[技术拆解](docs/technique.md) 按一次拖拽的时间顺序解释各层怎么配合，并列出可直接调整的参数。

## 参考与素材

牧场的构图和交互参考 [@imcharlsy 的演示](https://x.com/imcharlsy/status/2132294232258023530) 和 [Ian 的介绍](https://x.com/ianneo_ai/status/2132373907902750931)。鱼缸延续牧场的远近关系，用水草、鱼群和月光重新构图。四张静态背景由图像生成工具制作，详见[背景生成记录](背景生成记录.md)。云、动物、波纹、前景草叶和粒子由程序实时绘制。演示视频来自浏览器录制。
