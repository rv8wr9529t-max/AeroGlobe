# AeroGlobe 寰宇飞行 / AeroGlobe Flight Simulator

AeroGlobe 是一个运行在浏览器中的球形地球飞行模拟器。当前公开版本为 **v0.9.5 离线单文件版**，核心应用已经内嵌在 `index.html` 中。

AeroGlobe is a browser-based spherical-Earth flight simulator. The current public release is **v0.9.5 Offline Single-File Edition**, with the application embedded in `index.html`.

## 版本特点 / Release highlights

- 单文件离线入口：`index.html` 自包含 HTML、CSS、JavaScript 和运行所需数据。
- Offline single-file entry point: `index.html` contains the HTML, CSS, JavaScript, and runtime data required by the app.
- 不依赖 CDN、Node.js、PHP、数据库或外部 API。
- No CDN, Node.js, PHP, database, or external API is required.
- 适合直接部署到静态主机，也可以用本地 HTTP 服务器运行。
- Suitable for static hosting or local HTTP-server testing.

## 本地运行 / Run locally

不要直接双击 `index.html`。请使用 HTTP 服务器访问，否则浏览器的 `file://` 安全策略可能阻止本地资源读取。

Do not double-click `index.html`. Serve it over HTTP, because browser `file://` security rules may block local resource access.

Windows：

Windows:

1. 双击 `start-local.bat`。
2. Double-click `start-local.bat`.
3. 浏览器打开 `http://127.0.0.1:8080/`。
4. Open `http://127.0.0.1:8080/` in a browser.

Linux/macOS：

Linux/macOS:

```bash
python3 -m http.server 8080
```

然后访问 `http://127.0.0.1:8080/`。

Then open `http://127.0.0.1:8080/`.

## 静态部署 / Static deployment

对于 v0.9.5 离线单文件版，只需上传 `index.html` 到网站根目录即可。完整部署步骤见 [DEPLOY.md](DEPLOY.md) / For the v0.9.5 offline single-file edition, upload `index.html` to the site root. See [DEPLOY.md](DEPLOY.md) for the full deployment guide.

项目已经公开部署在 Manus：

The project is publicly deployed on Manus:

<https://aeroglobe-bskvvhnx.manus.space>

## 操作 / Controls

| 键位 / Key | 功能 / Action | 键位 / Key | 功能 / Action |
|---|---|---|---|
| W / S | 俯仰 / Pitch | Shift / Ctrl | 油门增减 / Throttle |
| A / D | 滚转 / Roll | Space | 刹车 / Brake |
| Q / E | 方向舵 / Rudder | G | 起落架 / Landing gear |
| F / V | 襟翼 / Flaps | T / R | 配平 / Trim |
| P | 暂停 / Pause | M | 地图与雷达 / Map and radar |
| C | 切换视角 / Camera | H | 帮助 / Help |
| J | HDG 自动驾驶 / HDG autopilot | Z | 自动驾驶开关 / Autopilot toggle |
| N / I | NAV / APPR 模式 / NAV / APPR modes | | |

移动端支持左侧虚拟摇杆、右侧油门滑杆和操作按钮。单指拖动画面可以环顾四周。

Mobile devices support a left virtual joystick, a right throttle slider, and action buttons. Drag the view with one finger to look around.

## 模拟内容 / Simulation content

- 球形地球、地形细节、昼夜和天气效果。
- Spherical Earth, terrain detail, day/night, and weather effects.
- 机场、跑道、导航台、ILS、MFD 地图和雷达模式。
- Airports, runways, navigation aids, ILS, MFD map, and radar modes.
- Cessna 172S、Airbus A320 和 F-16C 三种机型。
- Cessna 172S, Airbus A320, and F-16C aircraft.
- PFD、MFD、自动驾驶、WebAudio 音效和本地存档。
- PFD, MFD, autopilot, WebAudio effects, and local saves.

## 数据与许可 / Data and licenses

- 机场、跑道和导航台数据来自 OurAirports，采用 Public Domain 许可。
- Airport, runway, and navigation-aid data come from OurAirports and are public domain.
- 海陆轮廓来自 Natural Earth 10m，采用 Public Domain 许可。
- Coastline data comes from Natural Earth 10m and is public domain.
- 高程数据来自 AWS Open Data / Mapzen Terrarium，采用 CC0。
- Elevation data comes from AWS Open Data / Mapzen Terrarium under CC0.
- Three.js r160 采用 MIT 许可证。
- Three.js r160 is licensed under MIT.
- 其余代码为本项目原创，详见仓库中的 [LICENSE](LICENSE)。
- The remaining code is original to this project. See [LICENSE](LICENSE).

## 已知限制 / Known limitations

- 地形是全球 DEM 烘焙结果，不是卫星影像。
- Terrain is baked from a global DEM and is not satellite imagery.
- 航站楼、塔台和机库使用程序化简化几何。
- Terminals, towers, and hangars use simplified procedural geometry.
- 飞行模型用于浏览器模拟体验，不是审定级六自由度飞行模型。
- The flight model is designed for browser simulation, not certified six-degree-of-freedom data.
- 移动端帧率取决于设备 GPU，可在设置中降低画质。
- Mobile frame rate depends on the device GPU; lower the quality in settings when needed.

## 文档 / Documentation

- [部署说明 / Deployment guide](DEPLOY.md)
- [问题报告 / Bug report](BUG-REPORT.md)
- [修复报告 / Fix report](FIX-REPORT.md)
