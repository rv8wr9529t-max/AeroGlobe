# AeroGlobe ✈️ 寰宇飞行

> **A browser-based spherical-earth flight simulator — no install, no backend, no build step.**
> 浏览器里的球形地球飞行模拟器：纯静态站点，不用安装、不用后端、不用编译。

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Three.js](https://img.shields.io/badge/Three.js-r160-black.svg)](https://threejs.org/)
[![Airports](https://img.shields.io/badge/Airports-5%2C280-brightgreen.svg)](#data--credits)
[![Runways](https://img.shields.io/badge/Runways-6%2C469-brightgreen.svg)](#data--credits)
[![Navaids](https://img.shields.io/badge/Navaids-10%2C562-brightgreen.svg)](#data--credits)
[![Static site](https://img.shields.io/badge/Hosting-static%20only-orange.svg)](#deploy)

**[English](#english) · [中文](#中文)**

---

<a id="english"></a>
## English

### What is it?

AeroGlobe is a flight simulator that runs entirely in the browser. The Earth is a
real sphere (radius 6,371 km) rendered with a cube-sphere quadtree LOD terrain engine
(Three.js r160, inlined — no CDN, no external requests at runtime). You pick a
departure and a destination airport, take off from a real runway, follow a
great-circle route, and land with ILS guidance.

- **5,280 airports** (large + medium, OurAirports data) with real runway geometry —
  endpoint coordinates, headings, elevations and widths.
- **6,469 runways** — airport areas are automatically flattened so the physical
  runway matches the visible one.
- **10,562 navaids** — VOR / VOR-DME / VORTAC / NDB / DME, plus ILS localizer and
  glideslope on qualifying runways.
- **3 aircraft** with independent flight models and 3D models: Cessna 172S,
  Airbus A320, F-16C — each with its own gear / flap / control-surface animation.
- **PFD + MFD** — primary flight display and multi-function display (map / radar
  modes, destination marker, route, bearing, ETA), on-screen keyboard legend.
- **Autopilot** — HDG / NAV / APPR modes, per-aircraft speed targets, route cruise
  altitude and ETA computed from the aircraft's real cruise speed.
- **Day / night and weather** — sun position advances with flight time; wind,
  turbulence, clouds, haze and fog per weather preset; QNH adjustable in flight.
- **Touch support** — virtual stick with exponential response, throttle slider with
  step buttons and TOGA, rudder / trim / flap / pause / autopilot touch buttons.
- **Local saves** — settings and progress stored in `localStorage`, nothing leaves
  your machine.

### Screenshots

Real in-game screenshots from the live build:

![Start menu — pick an aircraft, airport, weather and time of day](docs/images/screenshot-menu.png)
![Takeoff roll — C172 on runway 01 at ZBAA, PFD and MFD map mode](docs/images/screenshot-flight.png)
![Radar mode — press M to switch the MFD to traffic radar](docs/images/screenshot-mfd.png)

The diagrams below describe the architecture and the keyboard layout.

![Architecture](docs/images/architecture.svg)
![Keyboard layout](docs/images/keyboard.svg)

### Quick start

**Windows (easiest)**

1. Download the [latest release](https://github.com/rv8wr9529t-max/AeroGlobe/releases)
   (or clone this repo) and unzip it.
2. Double-click **`start-local.bat`** — it starts a local server and opens
   `http://127.0.0.1:8080/` in your browser.
3. Close the command window to stop the server.

**macOS / Linux**

```bash
cd AeroGlobe
python3 -m http.server 8080
# open http://127.0.0.1:8080/
```

> ⚠️ **Do not double-click `index.html`.** Browsers open it as `file://`, and the
> same-origin policy blocks `fetch()` for the terrain and data files, so the game
> will stall on “Preparing the Earth…”. This is not a bug — use a local server
> (above) or deploy it to any static host.

### Deploy

Upload **all files** to any static host (GitHub Pages, Netlify, Vercel, a shared
host, …). `index.html` must be at the site root. No PHP, database or Node.js is
needed. All resource URLs are relative, so a sub-directory (e.g. `/sim/`) works
too. See [DEPLOY.md](DEPLOY.md). Enabling gzip / brotli is recommended: terrain
and data compress to about 3 MB.

> **Terrain files.** `assets/terrain/height.png` (4.3 MB) and `coast.png` (364 KB)
> are binary assets shipped in the **release zip** (GitHub's file API used for the
> initial push cannot carry binaries). Download the release zip for a complete
> runnable copy, or copy the two PNGs into `assets/terrain/` yourself. The game
> verifies their size against `assets/terrain/height.json` on load and reports a
> clear error if they are missing or mismatched.

### Controls

| Key | Action | Key | Action |
|-----|--------|-----|--------|
| W / S | Pitch (W down, S up) | Shift / Ctrl | Throttle up / down |
| A / D | Roll | Space | Brake |
| Q / E | Rudder (steer on ground) | G | Landing gear |
| F / V | Flaps down / up | T / R | Trim |
| P | Pause | M | Map / radar |
| C | Camera (chase / cockpit / wingtip / tower) | H | Help |
| Z | Autopilot on / off | N / I | NAV / APPR mode |
| J | HDG mode | `[` / `]` | HDG target ±5° |
| `=` / `-` | Autopilot speed ±5 kt | K / L | QNH ±1 hPa |
| Enter / Space | Expand the on-screen key legend (when focused) | | |

On touch devices: left virtual stick for pitch / roll, right throttle slider,
buttons for brake, gear, flaps, camera, map, pause and autopilot. Drag the view
with one finger to look around.

### Aircraft

| Aircraft | Role | Rotate | Cruise | Notes |
|----------|------|--------|--------|-------|
| Cessna 172S | Trainer / GA | ~50 kt | ~110 kt IAS | Short-field friendly, route cruise 1,800–3,000 m |
| Airbus A320 | Airliner | ~148 kt (full flaps) | ~276 kt IAS @ 9,000 m | ILS / APPR, Vapp ≈ 140 kt |
| F-16C | Fighter | ~135 kt (full flaps) | ~336 kt IAS @ 9,000 m | High thrust margin, watch fuel at full throttle |

### How it works

![Architecture](docs/images/architecture.svg)

- **Terrain**: 4096×2048 global elevation (AWS Terrarium DEM, baked to
  `height.png`) + Natural Earth coastlines. Sampled with longitude wrap-around
  and polar handling; airport pads are flattened along the runway segment so the
  physical surface and the visible surface agree (verified: 0 runway ends differ
  by more than 10 m after the v0.9.3 fix round).
- **Earth rendering**: cube-sphere quadtree, 6 faces, LOD with hysteresis, tile
  cache with LRU eviction, camera-relative coordinates (Float64 on CPU) to avoid
  GPU precision jitter at 6,371 km scale.
- **Flight model**: 3-DOF point mass + attitude-rate model, per-aircraft lift /
  drag / thrust tables, flaps, gear drag, ground effect, stall and terrain /
  water collision.
- **Navigation**: great-circle routes with a waypoint about every 80 NM, ILS
  localizer ±2.5° / glideslope ±1°, route progress / cross-track / ETA from live
  ground speed.
- **Quality**: `auto` / `high` / `low` — the auto mode samples real FPS (with a
  warm-up window and a probe to climb back up) instead of guessing from the
  first frame.

### Fix history

This repository is the **fixed** v0.9.3. The original release shipped with a
`BUG-REPORT.md` listing two known issues; three rounds of audit-and-fix followed:

- **Round 1** — 64 audited issues (loading, terrain, rendering, UI, instruments,
  flight model, autopilot, landing): 59 fully fixed, 3 partial, 2 not fixed.
- **Round 2** — take-off / controls (liftoff climb-hold, stick expo, keyboard
  slew), radar / MFD (destination marker, range control, fit-to-route), the
  resident on-screen keyboard legend, and a full mobile pass.
- **Round 3** — a full logic sweep found ~74 more issues (autopilot speed target
  hard-coded to 110 kt for all aircraft, route altitude / ETA hard-coded,
  APPR glideslope tracking, NZSP polar pad failure, quality `auto` mis-ranking,
  runway geometry vs. published length/heading, phantom runways, …) — most fixed
  and verified by Node simulation (`node --check` on both script blocks, HTTP
  200 on all assets, take-off / AP / APPR simulations).
- **Round 4** — landing / braking: the landed screen no longer swallows the
  brake key (it auto-pauses the rollout), the takeoff pitch floor no longer
  holds the aircraft up on approach, hard-landing limits were retuned
  (3.5 / 3.8 / 4.5 m/s), touchdown bounce is suppressed for 4 s, and A320 /
  F-16 get automatic speedbrakes plus reverse thrust on landing. Verified by
  Node simulation (C172 58 kt touches down at 1.01 m/s, A320 140 kt at
  1.21 m/s, F-16 165 kt at 1.20 m/s).
- **Round 5** — hard-landing crash removed on request: any sink rate now lands
  instead of crashing (F-16 touching down at 5.49 m/s lands instead of
  crashing); the landing score still rates the touchdown, and other touchdown
  failures (terrain, water, gear up, excessive bank, nose-down, stalled) are
  unchanged.

Details: [FIX-REPORT.md](FIX-REPORT.md). Original known issues:
[BUG-REPORT.md](BUG-REPORT.md). **Not yet verified in a real browser flight** —
the fixes are verified by code simulation, not by a live play-through; see the
“not fixed” list at the end of `FIX-REPORT.md`.

### Known limitations (not oversold)

- Terrain is 4096×2048 global elevation (~8–10 km/pixel); near-ground detail is
  procedural fields / noise, **not satellite imagery**.
- Terminals, towers and hangars are procedural simplified geometry generated by
  distance — no airport is individually modelled.
- The flight model is 3-DOF point-mass + attitude rates, not certified 6-DOF data;
  touchdown is judged from the runway rectangle and sink rate.
- VOR tuning / CDI navigation is not implemented (navaids are shown on the MFD
  and the nearest station's frequency is displayed).
- Mobile frame rate depends on the device GPU; switch to low quality in settings.

### Data & credits

- Airports / runways / navaids: OurAirports (Public Domain) — see
  [`assets/data/manifest.json`](assets/data/manifest.json).
- Coastlines: Natural Earth 10m land (Public Domain).
- Elevation tiles: AWS Open Data / Mapzen Terrarium (CC0).
- Three.js r160: MIT.
- Everything else in this repo is original code, MIT licensed.

### Contributing

Issues and pull requests are welcome — especially **real browser flight-test
reports** (aircraft, route, what happened vs. what should have happened, and a
screenshot if possible). Please check `FIX-REPORT.md` first: the “not fixed”
list is the best place to start.

### License

MIT — see [LICENSE](LICENSE).

---

<a id="中文"></a>
## 中文

### 这是什么？

AeroGlobe 是一个完全在浏览器里运行的飞行模拟器。地球是真实的球体（半径
6371 km），用立方球四叉树 LOD 地形引擎渲染（Three.js r160，全部内联，运行时
没有任何 CDN 和外部请求）。选出发机场和目的机场，从真实跑道起飞，沿大圆航路
飞行，用 ILS 进近着陆。

- **5280 座机场**（大型+中型，OurAirports 数据），跑道几何真实——端点坐标、
  朝向、标高、宽度齐全。
- **6469 条跑道**——机场区域按跑道线段自动平整，物理跑道面和可视跑道面一致。
- **10562 个导航台**——VOR / VOR-DME / VORTAC / NDB / DME，符合条件的跑道带
  ILS 航向道和下滑道。
- **3 种机型**，各自独立的气动参数和三维模型：Cessna 172S、Airbus A320、
  F-16C，起落架/襟翼/操纵面都有动画。
- **PFD + MFD**——主飞行显示和多功能显示器（地图/雷达模式、目的地标记、航路、
  方位、ETA），飞行中有常驻键盘含义板。
- **自动驾驶**——HDG / NAV / APPR 模式，分机型速度目标，航路巡航高度和 ETA
  按机型真实巡航速度计算。
- **昼夜与天气**——太阳位置随飞行时间推进；风、湍流、云、霾、雾按天气档位；
  飞行中可调 QNH。
- **触屏支持**——带指数曲线的虚拟摇杆、带步进按钮和 TOGA 的油门滑杆、方向舵/
  配平/襟翼/暂停/自动驾驶触屏按钮。
- **本地存档**——设置和进度存在 `localStorage`，不离开你的电脑。

### 截图

真实游戏截图（线上实机截取）：

![开始菜单——选机型、机场、天气和时间](docs/images/screenshot-menu.png)
![起飞滑跑——C172 在 ZBAA 01 跑道上，PFD 和 MFD 地图模式](docs/images/screenshot-flight.png)
![雷达模式——按 M 把 MFD 切到交通雷达](docs/images/screenshot-mfd.png)

下面两张图是架构图和键盘布局示意图（不是游戏画面）。

### 快速开始

**Windows（最简单）**

1. 下载 [最新 Release](https://github.com/rv8wr9529t-max/AeroGlobe/releases)
   （或 clone 本仓库）并解压。
2. 双击 **`start-local.bat`**，自动启动本地服务器并打开浏览器
   `http://127.0.0.1:8080/`。
3. 关闭命令行窗口即停止服务器。

**macOS / Linux**

```bash
cd AeroGlobe
python3 -m http.server 8080
# 打开 http://127.0.0.1:8080/
```

> ⚠️ **不要直接双击 `index.html`**。浏览器会用 `file://` 打开，同源策略会拦住
> `fetch()` 读取地形和数据文件，页面会卡在“正在准备地球…”。这不是 bug——
> 请用上面的本地服务器，或部署到任何静态主机。

### 部署

把**全部文件**上传到任意静态主机（GitHub Pages、Netlify、Vercel、虚拟主机都
可以）。`index.html` 必须在网站根目录。不需要 PHP、数据库、Node.js。所有资源
都是相对路径，放在子目录（如 `/sim/`）里也能跑。详见 [DEPLOY.md](DEPLOY.md)。
建议开启 gzip / brotli：地形和数据能压到约 3 MB。

> **地形文件。** `assets/terrain/height.png`（4.3 MB）和 `coast.png`（364 KB）
> 是二进制文件，首次推送用的 GitHub 文件接口传不了二进制，所以放在
> **Release 的 zip 包**里。想要完整可运行版本请下载 Release 的 zip，或自己把
> 这两张 PNG 拷进 `assets/terrain/`。加载时会按 `assets/terrain/height.json`
> 核对尺寸，缺失或不匹配会明确报错。

### 操作

| 按键 | 作用 | 按键 | 作用 |
|------|------|------|------|
| W / S | 俯仰（W 低头，S 抬头） | Shift / Ctrl | 油门增减 |
| A / D | 滚转 | Space | 刹车 |
| Q / E | 方向舵（地面转向） | G | 起落架 |
| F / V | 襟翼收放 | T / R | 配平 |
| P | 暂停 | M | 地图/雷达 |
| C | 视角（追尾/座舱/翼尖/塔台） | H | 帮助 |
| Z | 自动驾驶开关 | N / I | NAV / APPR 模式 |
| J | HDG 模式 | `[` / `]` | 目标航向 ±5° |
| `=` / `-` | 自动驾驶速度 ±5 kt | K / L | QNH ±1 hPa |
| Enter / Space | 展开屏幕上的按键板（获得焦点时） | | |

触屏：左侧虚拟摇杆控制俯仰/滚转，右侧油门滑杆，刹车、起落架、襟翼、视角、
地图、暂停、自动驾驶都有按钮；单指拖动画面可以环顾。

### 机型

| 机型 | 定位 | 抬轮速度 | 巡航 | 备注 |
|------|------|----------|------|------|
| Cessna 172S | 教练机/通航 | 约 50 kt | 约 110 kt IAS | 短跑道友好，航路巡航 1800–3000 米 |
| Airbus A320 | 客机 | 约 148 kt（满襟翼） | 约 276 kt IAS @ 9000 米 | ILS / APPR，进近速度约 140 kt |
| F-16C | 战斗机 | 约 135 kt（满襟翼） | 约 336 kt IAS @ 9000 米 | 推力余量大，全油门注意油量 |

### 工作原理

- **地形**：4096×2048 全球高程（AWS Terrarium DEM，烘焙成 `height.png`）+
  Natural Earth 海岸线。经度环绕采样、极区特殊处理；机场垫区沿跑道线段压平，
  物理面与可视面一致（v0.9.3 修复后复算：差 10 米以上的跑道端头为 0 个）。
- **地球渲染**：立方球四叉树，6 个面，LOD 带滞回，瓦片缓存 LRU 淘汰，
  相机相对坐标（CPU 侧 Float64）避免 6371 km 尺度下的 GPU 精度抖动。
- **飞行模型**：3 自由度质点 + 姿态速率模型，分机型升力/阻力/推力表，襟翼、
  起落架阻力、地面效应、失速、地形/水面碰撞。
- **导航**：大圆航路约每 80 NM 一个航点，ILS 航向道 ±2.5° / 下滑道 ±1°，
  航路进度/偏航/ETA 用实时地速算。
- **画质**：`auto` / `high` / `low`——auto 模式采真实帧率（带预热窗口和回升
  探测），而不是凭首帧猜。

### 修复记录

本仓库是**修复后的 v0.9.3**。原版自带 `BUG-REPORT.md` 列了两个已知问题，之后
做了三轮审计+修复：

- **第一轮**——审计出 64 项（加载、地形、渲染、界面、仪表、飞行模型、自动驾驶、
  着陆）：59 项完全修复，3 项部分修复，2 项未修复。
- **第二轮**——起飞/操纵（离地爬升保持、摇杆指数曲线、键盘速率）、雷达/MFD
  （目的地标记、量程控制、适配航路）、常驻键盘含义板、手机端全面改进。
- **第三轮**——全面逻辑扫查又发现约 74 项（自动驾驶速度全机型写死 110 kt、
  航路高度/ETA 写死、南极 NZSP 垫区失效、画质 auto 误降档、跑道几何与标称
  脱节、幻影跑道……），大部分已修复，并用 Node 仿真验证（两个 `<script>` 块
  `node --check` 通过、全部资源 HTTP 200、起飞/AP/APPR 仿真）。
- **第四轮**——着陆/刹车：落地结算屏不再吃掉刹车键（自动暂停滑跑）、起飞
  迎角下限不再在进近时把飞机顶住、重着陆阈值调到 3.5 / 3.8 / 4.5 m/s、
  接地后 4 秒抑制弹跳复飞、A320 / F-16 接地自动放减速板加反推。Node 仿真
  验证（C172 58kt 接地 1.01 m/s、A320 140kt 接地 1.21 m/s、F-16 165kt 接地
  1.20 m/s）。
- **第五轮**——按用户要求去掉重着陆坠毁判定：任何下沉率接地都不再坠毁
  （F-16 以 5.49 m/s 接地也能落地，不再坠毁）；接地评分仍按接地速度打分，
  其他接地失败判定（地形、水面、起落架未放、过大坡度、机头下冲、失速接地）
  不变。

详见 [FIX-REPORT.md](FIX-REPORT.md)，原版已知问题见
[BUG-REPORT.md](BUG-REPORT.md)。**尚未在真实浏览器里实飞验证**——修复是用代码
仿真验证的，不是实机飞出来的；“未修复”清单在 `FIX-REPORT.md` 末尾。

### 已知限制（不夸大）

- 地形是 4096×2048 全球高程（约 8–10 km/像素）；近地细节是程序化田块/噪声
  补足的，**不是卫星影像**。
- 航站楼、塔台、机库是按距离生成的程序化简化几何，没有哪座著名机场是单独建模的。
- 气动是 3 自由度质点 + 姿态速率模型，不是审定六自由度数据；接地按跑道矩形
  和下沉率判定。
- VOR 调谐 / CDI 导航还没做（导航台在 MFD 上显示，HUD 只显示最近台的频率）。
- 手机端帧率看设备 GPU；设置里可以切低画质。

### 数据与来源

- 机场/跑道/导航台：OurAirports（Public Domain），见
  [`assets/data/manifest.json`](assets/data/manifest.json)。
- 海岸线：Natural Earth 10m land（Public Domain）。
- 高程瓦片：AWS Open Data / Mapzen Terrarium（CC0）。
- Three.js r160：MIT。
- 其余代码为本项目原创，MIT 协议。

### 参与贡献

欢迎提 Issue 和 Pull Request，尤其欢迎**真实浏览器实飞测试报告**（机型、航路、
实际发生了什么、应该发生什么，最好附截图）。动手前请先看 `FIX-REPORT.md`，
末尾的“未修复”清单是最好的入手点。

### 许可证

MIT——见 [LICENSE](LICENSE)。
