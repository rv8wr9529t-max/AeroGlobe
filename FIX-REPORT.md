# AeroGlobe v0.9.3 修复报告（FIX-REPORT）

- 修复范围：`~/workspace/aeroglobe-fix/src/` 副本（`index.html`、`assets/data/airports.json`、`serve.ps1`）。**未动**用户原 zip 与 `/tmp/aeroglobe`；`BUG-REPORT.md` 原文未改。
- 审计底本：`audit-loading-terrain-render.md`（B1–B11，11 项）、`audit-ui-instruments-mobile.md`（UI B1–B15，15 项）、`audit-flight-model-autopilot-landing.md`（1-1～4-10，40 项），合计 66 项。
- 去重：UI B6 = 加载 B1 的 localStorage 部分；飞行 4-5 = 加载 B4 的日期变更线。**去重后 64 项**：完全修复 59 项，部分修复 3 项，未修复 2 项。
- 方法：每项先按审计给出的偏移/中文字符串定位原文，确认属实才改；同一文件串行改，每次 python 精确字符串替换（计数=1 才写），改完立即抽两个 `<script>` 块做 `node --check`。

## 验证证据（汇总）

- `node --check`：脚本 1、脚本 2 均通过（0）。另用 `vm.Script` 解析确认无语法错误。修复中曾出现 3 次语法回归（WebGL try 块误入 `var` 逗号序列、Mp 的 `try` 误入逗号序列、lh 正则替换多出 `,rp=`、PFD 的 `let` 误入逗号表达式），均已定位并修正、复查通过。
- HTTP 静态服务（`python3 -m http.server`，端口 18081）：`/`、`css/app.css`、`assets/data/manifest.json`、`assets/data/airports.json`、`assets/data/navaids.json`、`assets/terrain/height.png`、`assets/terrain/coast.png`、`assets/terrain/height.json` 全部 **200**。`index.html` 由 770,945 B 变为 781,164 B。
- 数据：`airports.json` 仍 5,280 座、`navaids.json` 仍 10,562 个；VAAM 修正后 le–he 距离 1,850.6 m（标称 1,850 m），le 距机场中心 603.8 m；全库跑道端头距机场中心 >30 km 的剩余 0 处。
- 解析量核对：`createImageBitmap` 0 次；`fetchWithTimeout` 5 处；`wrapLon`/`distM` 各 5 处；`effQ` 4 处；`vmoKt` 7 处。
- **未做浏览器实飞验证**：本任务无 live-browser 工具。飞行模型修复用解析计算验证（见 1-2、3-1 节），其余以 `node --check` + 静态定位 + HTTP 200 为证据。建议打包前在浏览器里实飞一遍 ZBAA 起降 + APPR 进近。

---

## 一、加载 / 地形 / 渲染（加载 B1–B11）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| B1 WebGL 创建失败静默卡死 + localStorage 无 try/catch | 修了 | 看门狗脚本加 `window.onerror` / `unhandledrejection` 兜底（出错即在 loading 区显示原因 + 重试按钮）；`oi=new wr(...)` 改为 IIFE 内 try/catch，失败调 `Dp()` 显示“WebGL 创建失败…换用支持 WebGL2 的浏览器/开启硬件加速”后重抛；`ee` 初始化 5 处 localStorage 读取改为 try/catch IIFE；`wh()` 与 d_() 的 4 处 `setItem` 包 try/catch | 原文定位：`oi=new wr({canvas:t_...})` 在 IIFE 顶层、无 try/catch 属实；改后 node --check 通过 |
| B2 看门狗失效 + 全链路无超时 | 修了 | 看门狗由单次 8s 改为每 1s 轮询：同时检查 `__aeroglobeBooted`、加载阶段 `__aeroglobeStage` 与进度时间戳 `__aeroglobeLastProgress`，停留 >15s 显示阶段名 + 重试按钮；主脚本首句不再置 `__aeroglobeBooted=true`，改为 `false`，仅在 `d_()` 加载全部成功、`showStart` 后才置 true；`showLoading()` 每次更新阶段/时间戳；新增 `fetchWithTimeout`（AbortController，15–20s），`Cd()` 的 fetch 与 Image 各加 20s 超时；机场/导航台 fetch 同样加 20s 超时 | 原文定位：看门狗只看 `__aeroglobeBooted`、IIFE 首句即置 true、`AbortController` 0 次属实；改后 node --check 通过 |
| B3 visible 集合只进不出 | 修了 | `Ir.update()`：不可见瓦片从 `visible` 删除并 `scene.remove(mesh)`（下次可见时 `p.mesh.parent||scene.add` 会重新加回）；缓存驱逐由每帧 1 个改为每帧最多 8 个（`cache.size>900` 时循环找最久未用的不可见瓦片） | 原文定位：`for(let h of this.visible)h.used!==this.time&&(h.mesh.visible=!1)` 无 delete 属实；改后 node --check 通过 |
| B4 日期变更线断崖（最大 415m） | 修了 | `h0()` 经度方向改为环绕采样：`r=((i*e)%e+e)%e`，`c=(o+1)%e`（4095 列与 0 列插值相接）；`_padBlend` 网格查找经度 ±180 回绕；`setAirports`/`_padBlend` 的经度差改用 `wrapLon()` | 审计实测 col0 vs col4095 最大差 415.3m（第 1214 行）已在审计中确认；新 `h0` 在 lon=180 时取 0 列、179.9° 时在 4095/0 列之间插值，缝合连续；node --check 通过 |
| B5 “自动”画质是摆设 | 修了 | 新增 `effQ()`：auto 时按设备选 low/high（`deviceMemory<=4` 或 `hardwareConcurrency<=4` 或触屏小屏 → low；否则看 FPS）；`p_()` 与 `d_()` 建 `Ir` 时用 `effQ()` 而非只判 low；`Ip()` 每 600ms 统计 FPS：auto 且 fps<28 降 low、fps>50 升 high（变化时才重建，避免频繁重建） | 原文定位：`quality==="auto"` 全文件 0 次、只判 low 属实；改后 node --check 通过 |
| B6 看门狗文案错（.js/.htaccess） | 修了 | 看门狗文案删除“.js 的 text/javascript”与“.htaccess”说法，改为：检查网络与 `assets/` 是否完整上传（尤其 `assets/terrain/height.png` 与 `assets/data/*.json`）、确认浏览器支持 WebGL | 改后 grep：看门狗脚本块内 `.htaccess` 0 次；node --check 通过 |
| B7 height.json 不验 ok/字段 | 修了 | `fo.load()`：先 `fetchWithTimeout` 取 meta，验 `ok`，再验 `width/height/scale/offset` 有限且 width/height>0、scale≠0，缺失/无效即抛错；两张地形图由 `Promise.all` 并发解码改为顺序解码（同时降低峰值内存，见 B8） | 原文定位：`Promise.all([fetch(i).then(p=>p.json()),Cd(e),Cd(t)])` 不验 ok 属实；改后 node --check 通过 |
| B8 地形解码峰值内存大 | 修了 | 同 B7：meta → height.png → coast.png 顺序解码，不再两张 4096×2048 同时在内存里解码；`Cd()` 的 `revokeObjectURL` 仍在 finally | 代码定位属实；node --check 通过；未做低端机 OOM 实测 |
| B9 serve.ps1 路径守卫/单线程阻塞/端口占用 | 修了 | 路径守卫补尾部分隔符：`$rootSep`，判定改为 `$full -eq $root -or $full.StartsWith($rootSep, …)`；`AcceptTcpClient()` 后设 `ReceiveTimeout/SendTimeout=5000`；端口占用时自动试 8080–8085，全部占用则友好提示并 `exit 1`（不再直接抛错），改用端口时打印提示 | 原文定位属实；**未运行验证**：本机无 PowerShell，仅按 PowerShell 5.1 语法人工核对 |
| B10 每帧固定分配（Cp） | 修了 | `Cp()` 的 `new A`×1、`new we`×6 改为模块级复用对象 `_cpV/_cpL/_cpC/_cpH/_cpA/_cpB/_cpD`（`setRGB/copy/lerp` 就地复用；`Ji.setFrame/Wt.setSun/Bo.color` 内部均为 copy，复用安全） | 原文定位属实；node --check 通过 |
| B11 数据异常（南极行全 0、珠峰仅 6,492m） | 未修 | 原因：这是 bake 进 `height.png` 的数据本身（南极 -85° 行全 0、全局最高 6,492m），代码无法凭空补出真实高程；已把 `rawHeightAt/heightAt` 的钳制由 `Math.max(0,…)` 改为 `Math.max(-500,…)`（见 4-7），避免将来负高程数据被抹掉 | 审计数据已确认；不编造地形数据 |

## 二、UI / 仪表 / 地图 / 移动端（UI B1–B15）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| B1 PFD 地平线不随横滚倾斜 | 修了 | `_drawAttitude()`：地平线/天空/地面/俯仰刻度绘制包在 `save/translate(c,h)/rotate(-roll)/translate(-c,-h)` 内，滚转指针与固定飞机符号保持不转 | 原文定位：只转小三角、不转姿态组属实；改后 node --check 通过（修复中曾把 `let` 写进逗号表达式导致语法错，已改为分号语句并复查通过） |
| B2 ILS 指针刻度差 2 倍 | 修了 | `_drawIls()`：菱形位置由 `n+h/2*l` / `r-u/2*c` 改为 `n+h*l` / `r-u*c`，满偏到外侧点（±h / ±u） | `Fg=2.5`、`kg=1`、圆点在 ±h/2、±h、菱形最多 ±h/2 属实；改后 node --check 通过 |
| B3 航线模式无目的/目的=出发仍按自由飞行 | 修了 | `_updateStartState()`：route 模式要求有目的且目的≠出发，否则禁用开始并提示；`_startFlight()` 同样守卫；`_setDest()` 拒绝与出发相同的目的并提示 | 原文定位：`_updateStartState` 只校验出发/机型、`wh()` 要求 route 才建航路属实；改后 node --check 通过 |
| B4 无效出发机场静默替换为 airports[0] | 修了 | `showStart()`：回退只找 ZBAA（删 `||this._airports[0]`），无效时 toast“出发机场 XXX 未找到，已回退到 ZBAA”；`wh()`：`Dt.byIcao(...)||Dt.byIcao("ZBAA")||Dt.list[0]`，未找到时 toast 回退提示 | 原文定位：`lastIcao→ZBAA→airports[0]`、`wh()` 用 `Dt.list[0]` 属实；改后 node --check 通过 |
| B5 按 H/点帮助同时弹暂停，关帮助后仍停暂停 | 修了 | `showHelp()` 删除调用 `hooks.onPause()` 的分支（帮助不再触发暂停）；`hideHelp()` 恢复焦点到打开帮助前的 `_lastFocus`（存在且仍在文档中时） | 原文定位：`showHelp` 内 `onPause()`、`hideHelp` 只关帮助属实；改后 node --check 通过 |
| B6 localStorage 无 try/catch | 去重，已修 | 同加载 B1（`ee` 初始化与 `wh()`/d_() 的读写均已包 try/catch；UI 侧 `Cg()` 本来就有 try/catch） | 见加载 B1 |
| B7 Z/N/I 绕过暂停/弹窗/输入框屏蔽 | 修了 | d_() 的 window keydown：暂停、任意 `.screen.is-open`、焦点在 input/textarea/select 时直接 return | 原文定位：原 handler 只有 `mode!=="flying"` 判断属实；改后 node --check 通过 |
| B8 PFD 顶部 HDG/SPD 模式灯永远不亮 | 部分修 | HDG：新增 KeyJ 进入 HDG 模式（保持当前航向），`l_()` 本来就以 `e.heading/e.altitude` 为默认目标，HDG 灯条件 `a&&r==="HDG"` 随之可亮；帮助栏键盘提示补 J/Z/N/I。SPD：**未复现**——`ee.ap.speed=110` 有限，`_drawModes` 的 SPD 条件 `a&&Number.isFinite(+n.speed)` 在 AP 接通时成立，未改 | HDG 入口缺失属实（全文件 ap.mode 写入只有 NAV/APPR）；SPD 按代码应能亮，需浏览器实测确认 |
| B9 MFD 长按计时器/右键 | 修了 | `Oo.setMode()` 切模式时先 `_cancelPress()`（清 `_press/_pressTimer`）；`_handlePointerDown` 只接受主键（`button!==0` 直接返回）；`_handlePointerUp` 加 `mode==="map"` 守卫；MFD canvas 加 `contextmenu` 禁默认菜单 | 原文定位：`setMode` 只清 `_hitCount`、`_handlePointerDown` 不查按键、`#mfd` 无 contextmenu 监听属实；改后 node --check 通过 |
| B10 搜索框 Enter 未选中时用旧出发机场 | 修了 | `_bindPicker` 的 Enter：下拉打开时选当前/首项；关闭时调新增 `_chooseByQuery()`，按输入内容搜首项匹配，找不到则 toast“未找到与‘XXX’匹配的机场”，不再走表单提交用旧机场 | 原文定位：Enter 只在下拉打开时选第一项属实；改后 node --check 通过 |
| B11 摇杆旋钮死区内也会动 | 修了 | `_updateStickFromEvent()`：旋钮 transform 改用死区后输出 `c/h × radius`，死区内输出 0 且旋钮不动 | 原文定位：旋钮用死区前原始偏移属实；改后 node --check 通过 |
| B12 触控布局只在加载瞬间判断一次 | 修了 | fh 构造函数新增 `_reevalTouchLayout()`，并监听 `resize` 与 `orientationchange` 重新评估（pointer:coarse / touch / 宽度） | 原文定位：构造函数一次性判断、无监听属实；改后 node --check 通过 |
| B13 落地结算机场名/评分评语阈值不一致 | 修了 | `showLanded()`：最近机场（30NM 内）只要不是出发机场就用最近机场名（删 `v>25` 才覆盖的逻辑）；评语阈值与评级统一为 120/320（<120 平稳、<320 偏硬、否则重着陆；评级 <120 A、<200 B、<320 C）；速率颜色阈值改为 ≥320 hard、≥200 firm | 原文定位属实；改后 node --check 通过 |
| B14 下拉关闭时按 ↓ 只打开不移动选中 | 修了 | `_bindPicker` 的 ArrowDown：已打开才 `_moveActive`，未打开只 `_runSearch` 打开下拉（不再立即对空列表移动） | 原文定位：`_runSearch` 异步、`_moveActive` 立即执行属实；改后 node --check 通过 |
| B15 航向 360° 显示 000 | 修了 | `gh()`：`Math.round(Ke(s))%360` 为 0 时改回 360 | 原文定位属实；改后 node --check 通过 |

## 三、飞行模型 / 自动驾驶 / 机型 / 着陆（1-1～4-10）

### 3.1 气动（1-1～1-8）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| 1-1 vsDamping 锁死爬升 | 修了 | 三机型 `vsDamping` 由 .08/.10/.12 降为 .02；`_updateAttitude` 的 `f=a.vsDamping*(c*2)` 改为仅 AP（assist≥.9）时 `f=a.vsDamping`，手动为 0 | 审计仿真（AP 目标 ±1300fpm 实际 A320 314fpm）已确认；改后 AP 阻尼为原来的 1/10，node --check 通过 |
| 1-2 A320/F-16 Vr 标定错 | 修了 | A320：`rotateSpeed 72→68`、`rotatePitch .14→.22`、`groundMaxPitch .14→.28`；F-16：`rotateSpeed 78→70`、`rotatePitch .12→.24`、`groundMaxPitch .16→.30` | 解析计算：A320 无襟翼俯仰 .28、85m/s 时升力/重量 1.20，满襟翼俯仰 .22、72m/s 时 1.04；F-16 俯仰 .30、85m/s 时 1.05。此前无襟翼需 ~103m/s（200kt）才能离地，现约 85m/s（165kt），满襟翼约 140kt。未做浏览器实飞仿真 |
| 1-3 持续满副翼滚转失控 | 部分修 | `_updateAttitude` 滚转阻尼项由 `-.15*o.rollRate` 加强为 `-.4*o.rollRate` | 未做 10–20s 满副翼仿真复测；滚转角未加硬限（F-16 需特技滚转），写明为缓解而非根治 |
| 1-4 刹车刹不住全油门 | 修了 | 三机型 `brakeDecel` 2/2.5/3 → 5/6/7 m/s²；地面滑行时刹车且地速 <0.5m/s 直接钉住（`r.brake&&hypot<.5` 时 vel 清零） | 审计：刹车减速小于全油门加速属实；改后刹车减速大于三机型全油门加速（2.88/3.43/6.68 m/s²），node --check 通过 |
| 1-5 地面风基本无效；顺风锁死最大俯仰 | 修了 | 地面气动系数 `nr` 由 `ae(j/4,0,1)`（只看地速）改为 `ae(max(j,W)/4,0,1)`（含空速，即含风）；地面俯仰项的迎角钳制为 `ae(t,-.3,.3)`，不再让顺风 alpha 饱和推满俯仰 | 原文定位属实；node --check 通过 |
| 1-6 失速后升力平台化 | 修了 | 超过 `alphaCrit+stallRange` 后升力系数追加衰减：`V*=max(.3,1-(E-alphaCrit-stallRange)*.8)` | 原文定位：Cl 冻结在 `ie*(1-stallDrop)` 属实；改后 node --check 通过 |
| 1-7 湍流死代码 | 修了 | `_stepFixed` 读取 `t.turbulence`（`a_()` 已传天气湍流 .1/.2/.55），非地面时每步给 velUp/velN/velE 加随机扰动（幅度 ∝ 湍流×步长） | 原文定位：`_stepFixed` 从未读 turbulence 属实；改后 node --check 通过 |
| 1-8 接地瞬间姿态清零 | 修了 | 接地分支由 `roll=0/rollRate=0/yawRate=0/pitchRate=0` 改为 `roll*=.5/rollRate*=.2/yawRate*=.5/pitchRate*=.2`（保留姿态、逐帧衰减） | 原文定位属实；改后 node --check 通过 |

### 3.2 自动驾驶 HDG/NAV/APPR + ILS（2-1～2-14）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| 2-1 APPR 航向道偏差符号反 | 修了 | `l_()`：目标航向由 `Ke(c.le.heading+clamp(localizer)*2.4)` 改为 `Ke(h.heading-clamp(localizer)*2.4)`（偏东 localizer>0 应左转，航向减小） | 审计复算 ZBAA01 偏东 0.5NM、localizer +5.77° 应左转属实；改后 node --check 通过 |
| 2-2 APPR 用错跑道端基准航向 | 修了 | 同上：用 `qc()` 返回的 `h.heading`（较近跑道头航向），不再用 `c.le.heading` | `qc()` 返回 `heading:Ke(h)`（较近端）属实；改后 node --check 通过 |
| 2-3 垂直环米/英尺混用 | 修了 | 目标垂直速度由 `clamp((i-s.alt)*.28,…)`（米当英尺/分钟）改为 `clamp((i-s.alt)*3.28084*1.2,-1300,1300)`（高度误差米→英尺，再按英尺/分钟限幅；100m 误差对应约 394fpm） | 审计：100m 误差只对应 28fpm、时间常数约 703s 属实；改后 node --check 通过 |
| 2-4 ILS 丢失静默降级 | 修了 | APPR 分支 `qc()` 返回 null 时断开 AP（`ee.ap.on=!1`）并 toast“ILS 信号丢失，自动驾驶已断开”，不再用陈旧航向/高度 | 原文定位：`qc()` null 时 t/i 不更新属实；改后 node --check 通过 |
| 2-5 HDG 模式无法进入 | 修了 | 新增 KeyJ 进入 HDG：接通 AP、`mode="HDG"`、快照当前航向/高度并 toast；`l_()` 本来就以当前航向/高度为默认目标，HDG 即航向+高度保持；帮助栏补 J 键提示 | 原文定位：ap.mode 写入只有 NAV/APPR 属实；改后 node --check 通过 |
| 2-6 航路 NAV 飞越终点无到达处理 | 修了 | `l_()` NAV 航路分支：`progress().totalRemainingNm*1852<2500` 时清除 `$t`、断开 NAV 并 toast“已到达目的地，航路已清除，自动驾驶断开” | `progress()` 返回 `totalRemainingNm` 属实；改后 node --check 通过 |
| 2-7 AP 接通强制放轮 | 修了 | `l_()` 的 `n.gear` 由 `!0` 改为 `s.gear>.5`（保持当前起落架状态） | 原文定位属实；改后 node --check 通过 |
| 2-8 AP 接通人工输入整体覆盖，断开跳变 | 部分修 | `c_()` 断开时置 `ee._apJustOff`，`u_()` 下一帧把 poll 的 pitch/roll/yaw 清零，避免断开瞬间杆量跳变。未调用 `fh.reset()`：它会把 `gear` 置 true（强制放轮），不安全；彻底的杆量超控断开需给 fh 加清轴 API，本次未做 | 原文定位属实；改后 node --check 通过 |
| 2-9 KeyN/KeyI 不快照航向/高度 | 修了 | KeyN/KeyI 接通时快照 `ee.ap.heading=Xe.state.heading`、`ee.ap.altitude=Math.round(Xe.state.alt)`；MFD 直飞回调同样快照高度 | 原文定位：只有 KeyZ 快照属实；改后 node --check 通过 |
| 2-10 NAV/APPR 无目标静默当航向+高度保持 | 未修 | 原因：无目标时保持当前航向+高度就是 HDG/ALT 保持行为，不改航向、不静默爬升/下降，与 2-5 的 HDG 实现一致；加提示会与正常保持逻辑冲突，故保留行为并在此说明 | 代码定位已确认；未改 |
| 2-11 大航向差滚转指令跳变 | 修了 | 删除 `l_()` 末尾 `|r|>60` 时绕过 28° 上限的 override（`n.roll=clamp(r*.008,-.5,.5)`），滚转指令统一走 `ae(r*1.6,-28,28)` 的平滑环 | 原文定位属实；改后 node --check 通过 |
| 2-12 速度环缺失 | 修了 | `l_()` 油门加速度修正：非 APPR 时按 `(ap.speed-ias)*.01` 修正（限幅 ±.2）；APPR 时按 `(110-ias)*.005` 修正后限幅 .22–.7 | 原文定位：`l_()` 全程不读 speed 属实；改后 node --check 通过 |
| 2-13 APPR 恒选最长跑道 | 修了 | APPR 分支不再直接用 `Rh(Nt)`（最长跑道），改为遍历 `Nt.runways` 用 `qc()` 选 ILS 距离最近的可用跑道，无可用时回退最长跑道 | `Rh()` 按长度降序取首个属实；改后 node --check 通过 |
| 2-14 APPR 下滑道目标与 qc() 基准不一致 | 修了 | 目标高度由 `Nt.elev+12+distNm*1852*tan3°` 改为 `thresholdElev + 沿跑道方向距离*tan3°`（沿跑道距离由 `distanceNm*cos(rawLocalizer)` 还原，用跑道头标高 `h.thresholdElev`） | 审计：ZBAA 两端标高 29/26m、机场标高 35m 属实；改后 node --check 通过 |

### 3.3 机型参数 + 主循环（3-1～3-8）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| 3-1 C172 maxPower 只有 120hp | 修了 | `c172.maxPower 89500→134226`（180hp） | 解析计算：62m/s 满油门推力约 1,732N，阻力约 1,134N，余量由 21N 增至约 600N；node --check 通过 |
| 3-2 三表不一致（lh 多 DA40/SR22/PA-28） | 修了 | `lh` 删至只剩 c172/a320/f16 三项（与物理 `Xc`、UI `Eh` 一致）；`sp()` 未知机型不再 throw，改为告警后回退 c172 | 原文定位属实；改后 node --check 通过 |
| 3-3 j0 缺 fuelCapacity/Vmo，低油量/超速告警恒失效 | 修了 | `Xc` 三机型补 `vmoKt`：C172 163、A320 350、F-16 800（kt）；`j0()` 的 state 补 `fuelCapacity` 与 `vmoKt` 字段，使 `_fuelDisplay`（`Ge(e,["fuelCapacity"])`）与 `_computeAlerts`（`Ge(e,["vmoKt"])`）能读到值 | `Xc` 本来就有 `fuelCapacity`（130/19000/3200），缺的是 state 透传与 `vmoKt`；`_fuelDisplay/_computeAlerts` 的读取路径已定位确认；改后 node --check 通过 |
| 3-4 燃油耗尽无熄火处置 | 修了 | `l_()` 燃油耗尽/发动机熄火时返回 null（AP 不再推油门保高度）；`u_()` 检测到 AP 接通且燃油耗尽时断开 AP 并 toast“燃油耗尽，发动机熄火，自动驾驶已断开”（一次）；`St.setEngine` 熄火时置 0（音效不再响） | 原文定位：`_stepFixed` 只关发动机、无提示/AP 干预属实；改后 node --check 通过 |
| 3-5 Ip 抛错即不可恢复 error 模式 | 修了 | `Dp()` 的错误框加“返回菜单”按钮（有 `__aeroBackToMenu` 时调 `Mp()`，否则刷新）与“刷新页面”按钮；`d_()` 注册 `window.__aeroBackToMenu=Mp` | 原文定位：`Ip` catch 只 `mode="error"`、无返回分支属实；改后 node --check 通过 |
| 3-6 切后台/失焦不自动暂停 | 修了 | `d_()` 注册 `visibilitychange`：切后台且正在飞行、未暂停时置 `ee.paused=!1` 并 `qe.showPause()` | 原文定位：`visibilitychange` 仅清按键+静音属实；改后 node --check 通过 |
| 3-7 Mp() 退出不重置飞行状态 | 修了 | `Mp()` 补：`ee.ap.on=!1`、`mode="NAV"`、`$i/$t/Nt/Th/Ki` 清空、`_fuelToasted` 复位，并用当前出发机场重建 `Xe=new So(...)`（try/catch 包裹） | 原文定位属实；改后 node --check 通过（修复中曾把 `try` 写进逗号序列导致语法错，已改为 IIFE 包裹并复查通过） |
| 3-8 F-16 vThrustZero 420 极速封顶约 Mach1.4 | 修了 | `f16.vThrustZero 420→600`（约 Mach2.05@40000ft≈605m/s） | 数值来源：任务给定约 600；改后 node --check 通过 |

### 3.4 着陆 / 接地 + 地形（4-1～4-10）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| 4-1 平飞/爬升撞地形判“成功着陆” | 修了 | `_landingFailure`：`velUp>0.5`（爬升/平飞）即判 terrain impact；加地速判据（`gs<20kt` 判无前向速度着陆）；加坡度判据（调用方用 `heightAt` 算 400m 基线坡度，`>0.6` 判陡坡地形着陆） | 原文定位：只看 `velUp>1`、`slopeAt` 全文件仅 1 次从未调用属实；改后 node --check 通过 |
| 4-2 物理地面与可视跑道面不一致（最大 176m） | 修了 | `_padBlend` 改为按**最近跑道**就近平整：取距查询点最近的跑道，用该跑道的均值标高（与可视 `_prepare` 的 `g=max(机场标高,跑道两端均值)` 同口径）作为平整标高，不再用全场单一 `_padElev`（最大值）；`heightAt` 用返回的 `elev` | 审计：HECA 05L/23R 两端 58/61m、机场单一 `_padElev`=115（抬高 57m）属实；改后该跑道物理面约 59.5m，与可视面一致；node --check 通过 |
| 4-3 VAAM 跑道端点数据错 73km | 修了 | **数据修正**：`assets/data/airports.json` VAAM 08/26 的 `le.lon 77.0127→77.7127`。数值来源：`he.lon 77.7299` − 跑道长 1,850m 沿航向 75° 的经度分量（1,787m ÷ (111,320×cos20.8°) ≈ 0.0172°）= 77.7127；且 `le.lat 20.812` 与 `he.lat 20.8163` − 1,850m 沿航向的纬度分量（0.0043°）一致。**代码校验**：`fo.setAirports` 中跑道端头距机场中心 >30km 时丢弃该端头（不参与平整半径/标高）并 `console.warn` | 修正后 le–he 距离 1,850.6m（标称 1,850m）、le 距机场中心 603.8m；全库端头 >30km 剩余 0 处；`airports.json` 仍 5,280 座、文件大小与原包一致（2,421,272B，紧凑格式未变） |
| 4-4 南极 NZSP 跑道两端物理地面差 2,835m | 修了 | `setAirports` 与 `_padBlend`：纬度绝对值 >80° 时用 3D 大圆距离 `distM()`（球面角距×6371km）代替经度×cos(lat) 的平面距离；`_padBlend` 网格查找经度回绕 | 审计：02T 端 lon −150.0593 与机场 lon −1 差 149°、cos≈0.0006 算出约 9,867m 超半径属实；3D 距离下两端距机场中心均约 4km 内，平整系数 k 均≈1，两端均为 2,835m；node --check 通过 |
| 4-5 日期变更线经度缝地面跳变 | 去重，已修 | 同加载 B4（`h0` 环绕、`_padBlend` 回绕、`wrapLon`） | 见加载 B4 |
| 4-6 旱地被判水面 | 修了 | `vo.surfaceAt()`：`isLand` 为假时再查 `heightAt`，>2m 的旱地判 ground（标高为实测高程），否则才判 water | 审计：ANYN/BGQQ/AYHK 等跑道端头 `heightAt>0` 却判水属实；改后 node --check 通过 |
| 4-7 低于海平面陆地/海面被钳 0 | 修了 | `rawHeightAt`、`heightAt`、`_padElev`、`xp()`、`_prepare`（机场/跑道标高与 `renderElev`）、`surfaceAt` 地面标高的钳制由 `Math.max(0,…)`/`Math.max(…,1)` 改为允许负值到 −500m | EHAM 标高 −3m、跑道 −4m 的例子已确认；改后 node --check 通过 |
| 4-8 全失速接地必判坠毁 | 修了 | `_landingFailure` 的失速判据由 `if(r.stall)` 改为 `if(r.stall&&t>1.5)`（下沉率 >1.5m/s 才判失速着陆；轻柔失速接地可着陆） | 原文定位属实；改后 node --check 通过 |
| 4-9 起落架判据 ≥0.9 且与未放同罪 | 修了 | `_landingFailure` 起落架判据由 `gear<.9` 放宽为 `gear<.5` 才判“起落架未放下”（.5–.9 为放下中，允许着陆；低空未放下告警仍在 `_computeAlerts` 里） | 原文定位属实；改后 node --check 通过 |
| 4-10 跑道边缘下沉率限值突变 | 修了 | `_landingFailure`：非跑道地面的限值由 `landingRateGround` 改为 `landingRateGround+0.5`（向跑道限值平滑过渡，边线外 1m 不再骤降） | 原文定位：跑道矩形边界外 1m 限值由 3.0 变 2.4 属实；改后 node --check 通过 |

## 未修 / 部分修清单

| 项 | 原因 |
|---|---|
| 加载 B11（南极行全 0、珠峰仅 6,492m） | bake 数据本身的问题，代码无法凭空补出真实高程；不编造数据 |
| 飞行 2-10（NAV/APPR 无目标） | 无目标时保持当前航向+高度是合理的 HDG/ALT 保持行为，不改 |
| 飞行 1-3（满副翼滚转失控） | 部分修：滚转阻尼 .15→.4 缓解，未做 10–20s 满副翼仿真复测，未加滚转角硬限 |
| 飞行 2-8（AP 断开跳变） | 部分修：断开时清零下一帧杆量；未用 `fh.reset()`（会强制放轮），彻底的杆量超控断开需 fh 加清轴 API |
| UI B8 的 SPD 灯 | 未复现：按代码 `ap.speed=110` 有限，AP 接通时 SPD 灯条件成立；HDG 灯已随 KeyJ 修复，需浏览器实测确认 |

## 其他说明

- `serve.ps1` 未在本机运行验证（无 PowerShell），仅人工核对 PowerShell 5.1 语法。
- 未做浏览器实飞验证（无 live-browser 工具）；建议打包前在浏览器实飞：ZBAA 起降、APPR 进近（ZBAA01/19）、航路 NAV 到达、燃油耗尽、移动端触控。
- 修复中出现的 3 次语法回归均已修正并复查通过，见“验证证据”。

---

## 第二轮改进（2026-11-28，用户实测反馈 5 项）

- 反馈来源：用户实测第一轮修复版后提出：① 起飞困难、刚离地就落地；② 雷达太简陋、看不到目标机场具体地点；③ 操纵杆很难控制；④ 飞行时要一块常驻键盘提示板（用户澄清：不是字太小，是要一块板）；⑤ 手机端体验需大幅完善。用户原话：问题是通病，非某机型/机场特有；“不着急，不差时间”，要求做扎实。
- 调查底本：`investigation-takeoff-controls-v2.md`（T1–T6）、`investigation-radar-keys-v2.md`（雷达+按键板）、`investigation-mobile-v2.md`（手机端 P0+P1）。
- 方法：同第一轮——先按调查给出的原文定位复核，串行改同一文件，python 精确字符串替换（计数=1 才写）；`index.html` 共 48 处替换全部落点成功，`css/app.css` 另有 10 处直接编辑 + 1 段新增样式。
- 文件变化：`index.html` 781,164 B → 790,185 B；`css/app.css` → 55,785 B。`BUG-REPORT.md` 原文未改；未打包 zip（打包由父代理做）。

### 验证证据（第二轮）

- `node --check`：两个 `<script>` 块均通过。另把脚本 2 另存为 `.mjs` 再验一次（模块目标下顶层 `return` 非法），排除 T3 改动把 `return rs` 写到函数外的可能——通过。本轮发现 1 次语法回归：仿真模型构建脚本曾把 T3 写成 `,rs};return rs}`（`return` 落到函数外）；`index.html` 本身一直是正确形式 `,rs;return rs}`（已 grep 核对），已修正构建脚本并复查通过。
- HTTP 静态服务（`python3 -m http.server`，端口 8932）：`index.html`、`css/app.css`、`assets/data/airports.json`、`assets/data/navaids.json`、`assets/data/manifest.json`、`assets/terrain/coast.png`、`assets/terrain/height.png`、`assets/terrain/height.json` 全部 **200**。
- 飞行模型仿真（Node，抽取模型 `/tmp/sim/model2.js`、harness `/tmp/sim/run4.js`，对照旧模型 `/tmp/sim/model.js`）：跑道海拔 35m、无风无湍流、C172 从 ZBAA 跑道头起飞、TAS 以节计、Vr 阈值 26m/s=50.5kt；每场景 90 秒。结果见下表（`r.takeoff` 一列验证 T3 事件是否真的传到 `step()` 调用方）。
- **仍未做浏览器实飞验证**（无 live-browser 工具）；手机端横屏净空、触控手感、MFD 折叠等只能以 CSS 估算 + 代码定位为证据，需真机/浏览器实测。

| 场景（新模型） | 离地 | 离地后 +5s 高度 | 离地后 +8s 高度 | 90s 内再落地/坠毁 | 90s 终态 |
|---|---|---|---|---|---|
| A：油门 1.0，Vr 后按住 S | t=11.37s，TAS 54.4kt，俯仰 9.0°，迎角 8.9°，Cl 1.11 | 31.5m | 46.7m | 无 | 436.8m，61.2kt，+1141fpm |
| C2：Vr 后松杆 0.5s | 同上 | 9.9m | 18.2m | 无 | 132.6m，110.6kt，+187fpm，俯仰 1.8° |
| C：Vr 后松杆 1s | 同上 | 13.8m | 21.1m | 无 | 132.5m，110.6kt，+187fpm |
| I：Vr 后松杆 2s | 同上 | 21.8m | 28.0m | 无 | 132.2m，110.6kt，+187fpm |
| D：初始油门 0.75，按住 S | t=15.35s，TAS 53.4kt，俯仰 9.5° | 22.8m | 27.2m | 无 | 234.0m，59.3kt，+697fpm |
| A320：Vr 120.5kt，按住 S | t=31.80s，TAS 179.7kt（见备注） | 39.3m | 96.5m | 无 | 915.5m，256.9kt |
| F-16：Vr 124.4kt，按住 S | t=12.97s，TAS 144.2kt | 32.3m | 97.6m | 无 | 3311.9m，212.9kt |

- 旧模型对照（同样输入）：C2/C 在离地后 5 秒内已落回地面（+5s 高度 0.0m、89kt 地面滑跑）；I 在离地后 5.65 秒重着陆坠毁（hard landing 3.7m/s）；且旧模型 `step()` 从未收到 `r.takeoff`（T3 缺 `return rs` 的直接证据）。
- 中间变体教训：第一版保持窗口只用“5 秒内”（`airborneTime<5`）时，C2/C/I 虽然 5 秒内不接地，但分别在离地后 +10.5/+10.9/+11.9 秒重着陆坠毁（3.5/3.8/4.3m/s）——因为中立配平迎角 0.02rad 在约 60kt 下升力只有重量的约 1/3。最终版改为“5 秒或 100m（两者都满足才退出）”，飞机有时间加速到约 110kt（该速度下配平迎角恰好能维持平飞），90 秒仿真全部存活。**这不是“松开杆永远不坠毁”**：完全不碰杆/不配平，飞机最终会进入约 110kt 的浅爬升巡航；要正常飞行仍需玩家操纵或配平，检查单与 Vr 提示已提示这一点。

### 二.1 起飞与操纵（T1–T6）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| T1 离地后自动保持爬升迎角 | 修了 | `_updateAttitude` 空中分支：离地后 `airborneTime<5 \|\| agl<100` 时俯仰弹簧目标迎角 `u=max(u, 0.14)`（约 8°），同时俯仰稳定性 ×0.35；退出后恢复正常配平 | 仿真：C2/C/I 离地后 +5s 高度 9.9/13.8/21.8m、5 秒内最低高度 0.10m（即离地偏移量，未触地）、90 秒内无再落地/坠毁；旧模型对照 C2/C 在 5 秒内已回地面、I 在 5.65 秒坠毁 |
| T2 降低抬头速度/抬头角/离地升力比、放宽地面俯仰上限 | 修了 | C172：`rotateSpeed` 28.3→26m/s、`rotatePitch` 0.09→0.07rad、`liftoffLiftFactor` 0.98→0.90、`groundMaxPitch` 0.18→0.22rad；A320：68→62m/s、0.22→0.17rad、0.28→0.32rad；F-16：70→64m/s、0.24→0.19rad、0.30→0.34rad；三机型 `liftoffLiftFactor` 均为 0.90 | 仿真：C172 离地 TAS 54.4kt（Vr 50.5kt 后 0.9 秒离地）、A320/F-16 均正常离地爬升；`index.html` 全文核对三机型参数 |
| T2 地面俯仰权限下限 | 修了 | `_updateAttitude`：`h=max(0.35, (TAS/controlSpeed)^2)`（原低速时只有 0.16，29kt 时仅 16%） | 代码定位属实；仿真离地俯仰 9.0° 正常建立 |
| T3 `_stepFixed` 缺 `return rs` | 修了 | `_stepFixed` 末尾 `,rs` 改为 `,rs;return rs}`（`return` 在函数内，已用 `.mjs` 解析复核排除顶层 return） | 仿真：新模型 `step()` 收到 `r.takeoff=true`（全部 7 个场景）；旧模型为 false。离地 toast 与落地结算屏的事件链恢复（浏览器实测待确认） |
| T4 初始油门被清零、缺起飞检查单与 Vr 提示 | 修了 | `bp()` 开始飞行：油门设 0.85（不再清零），toast 改为起飞检查单“`ZBAA · 可以起飞了 · 油门已推 85% · 50节后按住 S 抬头，离地后继续按住 S 爬升`”（6 秒）；TAS 到 50kt 时 toast Vr 提示一次（`_vrToasted` 守卫，`bp()` 里复位） | 代码定位：`er.reset()` 清零油门属实；仿真 D 场景（油门 0.75 恒定）t=15.35s 正常离地；toast 文案已 grep 核对 |
| T5 离地 2 秒内轻微下沉即判落地 | 修了 | 空中落地分支：`!onGround && airborneTime<2 && 下沉率<1.5m/s` 时不判落地，弹回空中（`alt=h+0.5`、上冲速度 ≥1m/s），否则走原落地逻辑 | 代码定位属实；仿真中该分支未触发（5 秒内最低高度 0.10m、无下沉），属于安全网，需浏览器实测观察 |
| T6 键盘 slew 太快、滚转无钳制、缺自动改平 | 修了 | `poll()`：键盘 slew 6→3/s（摇杆 14→6/s）；巡航滚转目标速率钳制为 `min(maxRollRate*1.3, 1.2)` rad/s；无滚转输入时改平项加 `+0.7`（`dihedral + assist*maxRollRate*0.7 + (无输入?0.7:0)`） | 代码定位属实；node --check 通过；滚转手感需浏览器实测 |
| T6 摇杆输出线性、死区圈不匹配 | 修了 | `_updateStickFromEvent()`：死区后输出加指数曲线（灵敏度低 2.2 / 中 1.6 / 高 1.2 次方）；CSS 死区圈 `inset` 42%→46.4%（与 12% 死区对应） | 代码定位属实；灵敏度档见手机端 M1 |

### 二.2 雷达与按键提示板

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| R1 MFD 不画目的地 | 修了 | 新增 `_drawDestination()`：目的地画菱形 + 双圈（8–10px）+ 加粗 ICAO 标签 + BRG/距离/ETA 一行；超出量程时钳制到圆边画箭头 + 距离，永不消失 | 代码定位：`nextAirport` 传进 MFD 但 `Oo` 内 0 次使用属实；`_drawMap` 与 `_drawRadar` 均已接 `_drawDestination`（全文 2 处调用 + 1 处定义） |
| R2 目的地被 `nearestMany` 16 个 / 60NM 截断 | 修了 | `setAirports` 附近机场列表改用全库过滤：目的地豁免 16 个上限与 28e4m（约 151NM）截断 | 代码定位：`nearestMany(lat,lon,28e4,null,16)` 属实；改后目的地在列表中永不缺席（浏览器实测待确认） |
| R3 航路航点无标签、活动航段不区分 | 修了 | `_drawRoute()`：航点画圆点 + ICAO 标签（下一航点加粗 + 箭头），活动航段加粗变色（`_apDist` 段宽 2.5px、颜色 `Ve.routeActive`） | 代码定位属实；node --check 通过 |
| R4 量程钉死 60NM、现成 `cycleRange()` 无人调用 | 修了 | 三路可调：MFD 滚轮（`wheel` 监听，`preventDefault`）、HUD 工具抽屉“−/＋/适配”三按钮（`onRangeMinus/onRangePlus/onRangeFit`，toast 显示当前量程）、`fitRange()` 一键适配航路（目的地 + 航路包络，量程档取 `Sn` 的下一档） | 代码定位：`cycleRange` 原 0 个调用方属实；改后全文 3 处调用；工具抽屉按钮已 grep 核对 |
| R5 雷达模式不画航路/目的地，`_drawRadarTargets` 是死代码 | 修了 | 雷达分支同样画航路与目的地标记；删除 `_drawRadarTargets` 定义与调用（全文 0 次残留） | 代码定位属实；node --check 通过 |
| R6 HUD 只有距离/ETA，无方位与偏航 | 修了 | HUD 导航卡加 BRG 行（`_navView` 返回 `brgText`，有偏航时追加“偏航 X.X NM”）；`_navView` 用 `Vt()` 算方位角 | 代码定位属实；node --check 通过 |
| K1 飞行中无常驻按键提示 | 修了 | HUD 左下角 PFD 上方新增 `.keys-legend` 常驻板（半透明、可点开/折叠）：默认核心行 `W/S 俯仰 · A/D 滚转 · Q/E 方向舵 · Shift/Ctrl 油门 · Space 刹车 · G 起落架 · F/V 襟翼`，展开后加 `C/M/P/Z/N/I/J/H`；触屏与粗指针设备下隐藏（`#app.is-touch` 与 `@media (pointer:coarse)`） | HTML + CSS 已 grep 核对（`.keys-legend` 样式 10 处）；帮助弹窗 `bg` 表同步补 Z/N/I/J 四行 |
| K2 键盘 Minus/Equal 调量程 | 未修 | 原因：任务只要求滚轮 + HUD 按钮 + 适配航路三路可调，已满足；再加两键需定位 `d_()` 的 keydown 链，锚点风险高，未硬加 | 滚轮/HUD/适配三路已接通（见 R4） |

### 二.3 手机端（P0+P1）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| M1 摇杆小、行程短、无灵敏度 | 修了 | 摇杆 132→148px、半径下限 38→52px、旋钮 54→60px；输出指数曲线（见 T6）；灵敏度低/中/高三档存 `aeroglobe.touchSens`（默认中），摇杆旁有 L/M/H 循环按钮，toast 提示当前档 | 代码定位属实；CSS 尺寸已核对；横屏手机摇杆缩至 100px（见 M4 备注） |
| M2 油门难精调 | 修了 | 油门列加高 182→224px；加 ±0.05 步进按钮与 TOGA 0.85 一键；拖动按 5% 吸附（`Math.round(l*20)/20`）；轨道刻度由 18px 改为每 25% | 代码定位属实；步进/TOGA 在 `_onTouchButton` 的 `thrUp/thrDown/thrTOGA` 分支 |
| M3 触控按钮缺失 | 修了 | 新增：暂停、自动驾驶开关/模式、方向舵左右（`yawL/yawR`，按住 ±1、松开/取消回 0，`_yawTouch` 进 `poll()`）；襟翼长按连发（500ms 后每 150ms 一步）；按钮分组上色（刹车红/起落架蓝/襟翼黄/AP 青）与间距 6→10px；起落架按钮文字随状态变（`_syncGearButton`：放下/收上/收放中） | 代码定位属实；`_buttons` 绑定与 `_onTouchButton` 分支已 grep 核对 |
| M4 平板 PFD/MFD 被摇杆/油门盖住 | 修了 | `setTouchLayout(true)` 时给 `#app` 加 `is-touch` 类；CSS 用 `#app.is-touch` 把竖屏 PFD/MFD 移到顶部左右并列（不再只依赖宽高断点） | 代码定位：原 CSS 只按宽高断点属实；`#app.is-touch` 样式 7 处 |
| M4 横屏手机仪表遮挡、中间无跑道视野 | 部分修 | 横屏手机仪表 27vh→18vh、HUD 上栏随之 27vh→18vh、摇杆 112→100px、油门 128→116px、按钮列 6 列→5 列；PFD/MFD 可折叠（默认只留 PFD，`mfd-folded` 类 + 右上角 MFD 按钮） | **横屏净空 ≥140px 未验证**：无浏览器实测，按 CSS 估算中心带约 130–160px（取决于机型与 HUD 卡片实际高度），不虚报达标，需真机实测 |
| M4 竖屏无横屏提示 | 修了 | 竖屏触控加建议横屏提示条（可关闭，`aeroglobe.hidePortraitHint` 记 localStorage） | 代码定位属实；node --check 通过 |
| M5 性能：平板横屏画质、FPS 滞回、仪表 DPR | 修了 | `effQ()`：触屏小屏（`pointer:coarse` 且宽 <1024）先 low（原只判竖屏/小宽）；FPS 滞回加 5 秒冷却（`_lastQChange`，5 秒内不重复升降档）；仪表 canvas DPR 上限 3→2（PFD/MFD 两处） | 代码定位属实；全文 `Math.min(2,Math.max(1` 2 处 |

### 第二轮未修 / 部分修清单

| 项 | 原因 |
|---|---|
| K2 键盘 Minus/Equal 调量程 | 见上表：三路可调已够，未硬加 |
| M4 横屏手机中间净空 ≥140px | 部分修：仪表已缩到 18vh + MFD 可折叠，但**未浏览器实测**，按 CSS 估算约 130–160px，未确认达标，需真机量 |
| T5 2 秒优雅窗口 | 修了但仿真未触发（无下沉场景），属于安全网，需浏览器实测观察 |
| A320 抬头速度 | 仿真发现 A320 在 Vr 62m/s 时升力不足（`de≥0.9·Cn` 需约 176kt），实际离地在 179.7kt；这是模型原有升力限制，非本轮引入，未改抬头逻辑 |
| 第一轮遗留部分修项（1-3、2-8、SPD 灯）与 `serve.ps1` 未验证 | 未变，见上文“未修 / 部分修清单”与“其他说明” |
| 浏览器实飞验证 | 仍未做（无 live-browser 工具）；建议打包前实飞：ZBAA 起降（松杆 0.5/1/2 秒）、MFD 目的地标记与量程、常驻按键板开合、手机横/竖屏触控 |

---

# 第三轮（2026-11-28）—— 全面逻辑扫查修复

扫查来源：`audit-sweep-systems-ui-v3.md`（S1–S12）、`audit-sweep-route-nav-fuel-weather-v3.md`（L1–L17）、`investigation-terrain-render-data-v3.md`（地形 2-1/2-2/2-3/3-1/3-2、画质 Q1–Q7、渲染 E1–E8、WebGL W1–W4、性能 P1–P6、数据 B-D1–B-D6、加载 B-L1–B-L3、部署 B-S1–B-S5）。三组补丁由三路并行作者写成后由总协调串行应用：S → L → T，每处替换断言原文恰出现 1 次（计数≠1 即整批拒写）；先在 `/tmp/applytest` 副本上试打，解决 6 处组间锚点冲突（见“组间冲突处理”），验证通过后再打到本副本；打完后本副本与测试副本 md5 完全一致（`d261a10fa1cd2537a37dd3c7864f4554`）。

全局验证：`index.html` 790,185 → 808,106 字节；两个 `<script>` 块 `node --check` 均通过；本地 HTTP 服务 8 个资源全部 200（`/` 808,106B、CSS、manifest、airports.json 2,420,579B、navaids.json 1,358,079B、height.png、coast.png、height.json）；`BUG-REPORT.md` 未动；未打包（由主代理打包）。

## 组间冲突处理（协调员在试打时解决，均写入 `patches/` 的补丁脚本本身）

| 冲突 | 处理 |
|---|---|
| L9 与 S8 同改“发动机失效”告警 | S8 已改（空中熄火且燃油≤一半即报），L9 跳过，视为已修 |
| L13 与 S6 同改 `_handleStartError` | S6 已改为 `_startErrorText(e)` 分类；L13 改为在该函数内加 `coincide` 分支（出发与到达机场坐标重合 → 中文提示） |
| T 的 B-D2 下滑道标高锚点与 L11 冲突 | L11 已把 `Math.max(0,…)` 改为 `Math.max(-500,…)`，T 的“不钳制”版跳过（真实标高 ≥-386m，两者等价） |
| T 的 B-D3 菜单返回锚点与 S1 冲突 | S1 在 `showStart` 前插入了 `qe.hideLoading(),`，T 锚点相应更新，过滤照常加上 |
| T 的 B-D5 BEG 频率与 L10 冲突 | L10 已把 11.495 改为 114.95，T 跳过重复改写 |
| T 的 W1/W4 提示锚点被 T 自身 B-D3 破坏 | B-D3 在 `window.__aeroglobeBooted` 后插入注释，W1 锚点改用不受影响的 `__aeroglobeStage='ready'…requestAnimationFrame(Ip)` |
| T 的 `--check-only` 自身 bug | `check_only_rep` 参数错位导致 `%d` 格式化崩溃，已修（接受 `(text, old, new, label)` 四参） |

## S 组（系统/UI，S1–S12）—— 28 处替换，全部修了

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| S1 返回菜单按钮无效 | 修了 | `Mp()`/`showStart()` 调 `hideLoading()`；`hideLoading()` 300ms 后设 `display:none` + `hidden`，清内联 `display:flex`；`Dp()` 销毁 DOM 后 `showLoading()` 按原 HTML 恢复 loading-inner 并重缓存引用 | 锚点 1 次；node --check 通过 |
| S2 暂停/坠毁音效不停 | 修了 | `Ip()` 暂停/坠毁分支停 `St.*`（含 `setGearMoving`）；`_handleVisibility` 切回时用 DOM 判暂停/坠毁屏拦 `resume`；新增 `St.resume()` 供恢复飞行时调用，防“恢复后一直静音” | 锚点 1 次；node --check 通过 |
| S3 坠毁结算速度/机场/高度恒错 | 修了 | `_crash()` 清零前快照速度/高度/最近机场到 `Xe._crashSnapshot`；结算用快照值，机场用 `Dt.nearest` 不限半径（机场库空时才回退出发机场） | 锚点 1 次；node --check 通过 |
| S4 落地结算起飞后不消失、Esc 关不了落地/坠毁屏 | 修了 | `Ki.takeoff` 分支调 `hideLanded()`；Esc 在落地屏 = `hideLanded()`（继续滑行），坠毁屏 = `hideCrash()+setPaused(false)+onQuit()`（回菜单） | 锚点 1 次；node --check 通过 |
| S5 切后台自动暂停丢弃落地结算屏 | 修了 | 落地结算屏开着（`_landingOpen`）时不自动暂停，结算屏保留 | 锚点 1 次；node --check 通过 |
| S6 启动失败总写“地形/机场数据”文案 | 修了 | `_handleStartError` 按错误文本分类（数据/WebGL/机型/其他，前 80 字） | 锚点 1 次；node --check 通过 |
| S7 设置损坏/静音字符串/音量不同步 | 修了 3/4 | v1 JSON 损坏时 `removeItem` 清理；muted 字符串/数字显式解析；音量 input 时也写 v1 | 锚点 1 次；node --check 通过 |
| S8 发动机失效告警死分支 | 修了 | 改为燃油判据：空中熄火且燃油≤一半（或未知）即报 | 锚点 1 次；node --check 通过 |
| S9 HUD 阶段不分起飞滑跑/着陆滑跑 | 修了 | 用 `state.landed` 区分：已接地时 >2kt 为“着陆滑跑”，否则“停机” | 锚点 1 次；node --check 通过 |
| S10 HUD 方位指终点而非下一航点 | 修了 | `u_()` 按 `progress.activeIndex+1` 把下一航点经纬度挂进 HUD 数据（直飞优先），`_navView` 有 `nextWp` 时方位指下一航点 | 锚点 1 次；node --check 通过 |
| S11 无目的地时适配航路静默失败却 toast 成功 | 修了 | `fitRange()` 返回布尔值，hook 按返回值 toast 成功或“自由飞行：无目的地，无法适配航路” | 锚点 1 次；node --check 通过 |
| S12 按键板只能鼠标点开 | 修了 | HUD 加 keydown：焦点在 `.keys-legend` 上按 Enter/Space 切换（Space 阻止冒泡防同时刹车），`destroy()` 解绑 | 锚点 1 次；node --check 通过 |

## L 组（航路/导航/燃油/天气，L1–L17）—— 33 处替换，L12 未修

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| L1 AP 速度目标全机型硬编码 110kt | 修了 | 改用密度换算的 IAS：C172 ~104kt@3000m、A320 ~276kt@9000m、F-16 ~336kt@9000m（夹到 VMO−5kt），加高度积分项；`=`/`-` 键 ±5kt 调速 | Node 仿真（真 `So`，300s 巡航）：A320 9000→8934m 后稳定、IAS 282kt；F-16 下沉 10m、IAS 350kt；C172 下沉 1m、IAS 104kt（旧律 A320 120s 即掉到 8625m 且加速下沉） |
| L2 航路巡航高度硬编码 9000m | 修了 | C172 按航路长度 1800/2400/3000m，喷气机 9000m；NAV 不再强制最低 1800m | 锚点 1 次；仿真见 L1 |
| L3 ETA 硬编码 420kt | 修了 | 单段/总 ETA 与 `progress()` 改用机型巡航速度 | ZBAA→ZSPD 593NM：C172 ~295 分钟（旧 84.8 分钟）、A320 ~80 分钟、F-16 ~65 分钟 |
| L4 APPR 油门/垂直环失调 | 修了 | 油门按机型 Vapp 闭环（增益 0.005→0.02，夹 ±0.1→±0.25），下滑道下降率前馈 + 积分 + 配平卸载 | Node 仿真 120s（10NM 外截获）：A320 Vapp 140kt 最高高于下滑道 6m、终态 +6m/149kt；C172 65kt +5m/67kt；F-16 170kt +2m/180kt（旧律 A320 稳定 180kt、−560fpm、2 分钟后高 50–100m 且扩大） |
| L5 PFD ILS 与 AP 选跑道不一致 | 修了 | PFD ILS 改用与 AP 相同的最近跑道选择（`_L_nearestRwy`） | 锚点 1 次；node --check 通过 |
| L6 太阳角冻结 | 修了 | 太阳高度角随飞行时间推进（1/3600 小时/模拟秒，飞行与菜单预览均推进）；暂停菜单可改时间/天气，暂停中改只动太阳/风不重建飞机 | 锚点 1 次；node --check 通过 |
| L7 F-16 巡航油耗偏高 1.3–2× | 修了 | 油门分段油耗：0.5 油门 2,304kg/h（目标 2000–2500），全油门 5,760kg/h 不变 | 计算：1.6×(0.15+0.5×0.5)=0.64kg/s=2,304kg/h |
| L8 风恒 240°、风速不足、QNH 恒 1013.25 | 修了 | 风速因子 0.65–0.85→0.9–1.0；风向 240°±25° 缓漂约 31 分钟周期；K/L 键 ±1hPa 调 QNH（950–1050） | 锚点 1 次；node --check 通过 |
| L9 发动机失效告警死分支 | 修了（经 S8） | 见组间冲突：S8 的燃油判据已等价修复，L9 跳过 | 锚点在 S 后为 0 次（已修），node --check 通过 |
| L10 BEG 频率 11.495MHz | 修了 | `navaids.json` BEG 11.495→114.95MHz | JSON 核对：其余 2601 个 VOR-DME 均在 108.2–117.9MHz |
| L11 `qc()` 标高钳制 ≥0 | 修了 | `Math.max(0,…)`→`Math.max(-500,…)` | 锚点 1 次；EHAM 约 4m 不再被抬高 |
| L12 `radial()`/`signalStrength()` 死代码 | 未修 | 无 VOR 调谐旋钮与 CDI，接通等于新做一套 VOR 导航功能，超出补丁范围；硬塞最近台方位会误导 | — |
| L13 两机场坐标重合时报错误导 | 修了 | `_startErrorText` 加 `coincide` 分支，提示“出发与到达机场坐标重合” | 锚点 1 次；node --check 通过 |
| L14 795 座机场无跑道 | 修了（部分） | 无跑道机场出生航向取最近有跑道机场的跑道方向并 toast 提示，不再静默 0°；出发选择过滤见 T 组 B-D3 | 锚点 1 次；node --check 通过 |
| L15 地面可接通 AP | 修了 | `c_()` 地面拒绝接通；`l_()` 地面不输出 AP 指令 | 锚点 1 次；node --check 通过 |
| L16 HDG 无航向选择器 | 修了 | `[`/`]` 键 ±5° 调目标航向 | 锚点 1 次；node --check 通过 |
| L17 “起落架未放下”低空平飞误报 | 修了 | 加“正在下降（vs<−100fpm）或 ILS 已显示”条件 | 锚点 1 次；node --check 通过 |
| A320 离地仍要 179.7kt（第二轮遗留） | 修了 | 根因是地面俯仰权限（非升力）：只改 A320——`rotateSpeed` 62→52m/s、`groundPitchSpring` 1→0.7、`groundPitchStability` 0.8→0.5（仅地面段）、`flapCl0` 0.6→0.85 | 全补丁后 Node 仿真（从最终文件抽 `So`/`Xc`）：满襟翼 148.3kt 离地（旧 178.9kt）、15 秒后 142m、无触地；无襟翼 160.8kt；轻拉杆（0.6）189.2kt；F-16 满襟翼 135.1kt；C172 松杆 2 秒后 10 秒内最低 0.1m、无坠毁、10 秒后 21.2m（第二轮起飞保持有效） |

## T 组（地形/渲染/画质/WebGL/性能/数据/加载/部署）—— 66 处锚点，8 项跳过

### 地形

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| 2-1 NZSP `_padBlend` 极区失效（第一轮修复实测失效） | 修了 | `\|lat\|>80` 时直查机场列表（`distM` 全经度大圆扫描）；另修 `round(lon)=180` 的格子键回绕 | Python 复算：NZSP le 大圆距中心 3792m、he 556m，padRadius 5571m；新混合起点 R−1800=3771m，le 处 k≈0.9997，物理面 ≈2834m（旧 0m，与可视 2835m 差 2835m）；出生不再从 2835m 瞬移到 0m |
| 2-2 跑道端头过渡带 | 修了 | 过渡带起点由 `0.45R` 改为 `R−1800`（最远端头距离），跑道全长 k=1 | T 组复算：旧 75 个端头差>10m（最大 LTAW 04/22 le：可视 567m/物理 747.1m/原始地形 1057.1m、k=0.63、差约 180m；ZUCK he 物理面低于可视面 33.1m），新逻辑 `\|物理−可视\|>10m` 的端头为 0 个 |
| 2-3 最近跑道按中点距离选、机场标高抬高跑道 | 修了 | 最近跑道改按到跑道线段的距离选；`el`/`_prepare`/`xp()` 一律用最近/最长跑道端点均值，不再用机场标高抬高 | 复算旧中点误选 5 处（SVAC 29.5m、HLLQ 25.0m、LLNV 13.5m、HLTD 13.0m、DABC 10.5m）；新 `xp()`：HLLQ 657.0m、LLNV 405.0m、HLTD 339.5m、HECA 115.0m，与最长跑道可视面一致 |
| 3-1 低洼陆地 0–2m 被判水 | 修了 | `surfaceAt` 豁免 `heightAt>2` 改为 `>0`；coast 阈值三处统一 0.55（小地图 0.5→0.55、`r_()` 高程阈值 0.4→0） | 复算旧规则下 coast<0.55 且 0≤raw≤2 的端头 48 个/20 座机场（与审计一致）；放宽到全部机场为 135 个/69 座，新规则全部脱险 |
| 3-2 `slopeAt` 死代码、坡度阈值过松 | 修了 | `slopeAt` 中间分量字面量 `1` 改为坡度幅值 `Math.hypot(东西,南北)`，经 `a_()` 接入 `_stepFixed`（无 `slopeAt` 时回退双轴 `heightAt` 差分）；`_landingFailure` 阈值 0.6（≈31°）→0.25（≈14°） | 锚点 1 次；node --check 通过 |

### 画质（Q1–Q7）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| Q1 首帧 FPS 垃圾误降档 | 修了 | `bh` 首帧以 `Fo` 初始化，首帧不采样 | 锚点 1 次；node --check 通过 |
| Q2 切后台返回误降档 | 修了 | `s−bh>5000ms` 的窗口直接丢弃不采样 | 锚点 1 次；node --check 通过 |
| Q3 28–50fps 死区困在 low | 修了 | 40–50fps 且 `_autoLow` 时连续 10 个窗口（约 6 秒以上）探测回升到 high | 锚点 1 次；node --check 通过 |
| Q4 `effQ` 强制 low 时 `Ip` 翻转 `_autoLow` | 修了 | `effQ` 设备强制 low 时置 `ee._forcedLow`，`Ip` 不翻转 `_autoLow`/不调 `p_()`；`p_()` 同档时只同步 pixelRatio、不重建 | 锚点 1 次；node --check 通过 |
| Q5 手动切画质不重置自动逻辑 | 修了 | 手动切画质重置 `_autoLow`、`_probeWins`、`_lastQSwitch` | 锚点 1 次；node --check 通过 |
| Q6 DPR 同步缺失 | 修了 | `d_()` 建好 `Ir` 后调一次 pixelRatio 同步并种下 `_lastEffQ`；`resize` 监听同样同步 | 锚点 1 次；node --check 通过 |
| Q7 `p_()` 重建丢时间与视距 | 修了 | 重建保留旧 `Wt.time`/`uTime` 与 `maxDistance` | 锚点 1 次；node --check 通过 |

### 渲染（E1–E8）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| E1 LOD 无滞回、父瓦片先消失 | 修了 | `_maxLevelFor` 加 15% 滞回（已缓存瓦片需近 15% 才分裂），父瓦片保留到待建子瓦片建好再移除 | 锚点 1 次；node --check 通过 |
| E2 drawList 上限与 `_collect` 无预算 | 修了 | drawList 上限 520→720 并记 `console.warn`；`_collect` 超 1200 个候选叶即停（同为 P4 预算） | 锚点 1 次；node --check 通过 |
| E3 驱逐每逐 1 个重扫全表（约 8×900/帧） | 修了 | 每帧对不可见瓦片排序一次取 LRU 前 8 个 | 锚点 1 次；node --check 通过 |
| E4 跨瓦片法线接缝 | 未修 | 需重算邻瓦片高度并改 `_buildTile` 结构，低严重度、无安全小补丁 | — |
| E5 T 型裂缝 | 未修 | 需补裂缝几何/改裙边，低严重度、无安全小补丁 | — |
| E6 `_buildTile` 逐顶点 `new A` 分配 | 修了（部分） | 法线循环每顶点 `new A` 改为复用 `this._tmpB`；`g()` 的逐顶点对象分配未动 | 锚点 1 次；node --check 通过 |
| E7 逐帧小额分配 | 未修 | `Array.from(visible)` 与逐候选 `Pd()` 仍在，属常驻小额分配，留待后续重构 | — |
| E8 死代码 `buildQueue` | 修了 | 删除 | 锚点 1 次；node --check 通过 |

### WebGL（W1–W4）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| W1 静默 WebGL1 回退 | 修了 | 启动校验 `capabilities.isWebGL2`，非 WebGL2 记 `console.warn` + 置旗，`d_()` 就绪后 toast 提示 | 锚点 1 次；node --check 通过 |
| W2 上下文丢失无处理 | 修了 | `#gl` 加 `webglcontextlost/restored` 应用层监听：丢失时暂停飞行模拟并 toast，恢复后 toast | 锚点 1 次；node --check 通过 |
| W3 着色器错误无界面 | 修了 | `oi.debug.onShaderError` 接 `Dp()` 显示着色器失败（旧仅 `console.error`） | 锚点 1 次；node --check 通过 |
| W4 软件渲染无提示 | 修了（部分） | `WEBGL_debug_renderer_info` 探测 SwiftShader/llvmpipe 等软件渲染并 toast 提示；antialias 档位切换未动（需重建上下文） | 锚点 1 次；node --check 通过 |

### 性能（P1–P6）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| P1 低帧率 = 慢动作 | 修了 | 选“按墙钟追赶”：`Ip` 的 dt 钳制 0.1s→0.25s（5fps 时由 0.5× 慢动作恢复实时；低于约 4fps 仍会变慢，受 `So.step` 64 步上限约束，代码注释已写明） | 锚点 1 次；node --check 通过 |
| P2 菜单/暂停/出错全速渲染 | 修了 | `Ip` 在 `document.hidden` 时直接返回、出错模式停渲染、菜单/暂停/坠毁按约 1/3 帧率渲染 | 锚点 1 次；node --check 通过 |
| P3 每帧分配 | 未修 | `Rp/Ah/Sh/i_/u_` 的每帧分配需跨函数重构，低严重度、无安全小补丁 | — |
| P4 `_collect` 无预算 | 修了 | 与 E2 同修（`_collect` 1200 预算 + drawList 720 上限 + 截断日志） | 锚点 1 次；node --check 通过 |
| P5 襟翼 interval 泄漏 | 修了 | `_onWindowPointerUp` 也清除襟翼 interval（旧：拖出按钮外松开即泄漏，每 180ms 步进一次） | 锚点 1 次；node --check 通过 |
| P6 纹理缓存 FIFO 非 LRU | 修了 | 跑道/数字纹理缓存访问时 delete+set 刷新顺序，`_evictTextures` 的 FIFO 实质变为 LRU | 锚点 1 次；node --check 通过 |

### 数据（B-D1–B-D6）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| B-D1 12 条跑道几何错 | 修了 | EFPR/LHTL/MDLR（le≡he，几何 0m）删跑道并记 `console.warn`；其余 9 条端点航向与几何方位角偏差 ≤2.4°（端点自洽），标称长度改为几何长度：DTTG 1128→3009、YDLQ 600→1474、ESGP 1085→2032、VEAN 1120→280、VASU 2905→1103、VIHR 3120→1214、EPRZ 2085→824、CYYD 1524→2289、VRMH 2465→1232（脚本内断言复算值与期望值差 <2m） | JSON 核对：跑道总数 6472→6469；EFPR/MDLR 跑道为空，LHTL 剩另一条 14L/32R；无跑道机场 795→797（新增 EFPR/MDLR 两座） |
| B-D2 长度/航向用标称值（`trueLength` 已算却未用） | 修了 | `y0` 长度恒用几何长、`_prepare`/`qc` 恒用几何长/几何航向，航向/长度不符记 `console.warn`；`qc` 下滑道基准不再把负标高钳到 0（EHAM 约 4m）；`s_()` 出生航向随 `y0` 几何航向自动修正 | 复算最长跑道 le 航向误差 >10° 的机场 46 座（含 le≡he 无效值 LHTL/MDLR，去掉后为审计的 44 座），反向 ~180° 为 KCLT、NTGV、PATK、UUYY，另 SAOC 133.7°、YSWS 92.6°、CYIV 57.0°、NZSP 42.7° |
| B-D3 53 座大型机场无跑道 | 修了（移出出发选择） | 无可靠来源补跑道，故两处 `showStart` 只传有跑道的机场；`wh()` 中无跑道的已保存/输入出发机场回退 ZBAA 并 toast | 复算无跑道机场 795 座、大型 53 座（含 FALE/SBRF/SBSV） |
| B-D4 宽度离群值 | 修了 | 13 条改为 45m：YSWS 476、KX51 152、VYNT 152、LESA 122、PAIL E/W 与 N/S 各 122、ORAA 103、EDTM/LLER/RKJB 0、CN-0316 6、EIWT 7、KCMA 6 | JSON 核对：YSWS 05/23 宽度 45m |
| B-D5 BEG 频率 | 修了（经 L10） | 11.495→114.95MHz；`O0` 另加 VOR 波段外频率 `console.warn` | JSON 核对：BEG 114.95MHz |
| B-D6 ICAO 非 4 字/IATA 为空/标高 0 等杂项 | 未修 | 无功能影响且无可靠修正来源；`xp()` 改用跑道均值后 TJ-0011/ZSTX 的出生标高问题已顺带解决 | — |

### 加载校验（B-L1–B-L3）与部署（B-S1–B-S5）

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| B-L1 加载后不核对 manifest | 修了 | `d_()` 加载后取 `manifest.json` 核对机场/跑道/导航台计数，不符只记 `console.warn` 不阻塞启动；字节比对未做（需额外请求，manifest 字节由补丁脚本写盘时重算） | manifest 核对：airports 5280、runways 6469、navaids 10562，与 JSON 实际一致；文件字节与 manifest 一致（airports.json 2,420,579B、navaids.json 1,358,079B） |
| B-L2 丢弃/改写静默、lon 未校验 | 修了 | `x0/Nd/O0` 补 lon 范围校验，丢弃/改写记 `console.warn` 并计数，重复 ICAO 计数并警告；`y0` 宽度 <8m 改写与 >100m 均记日志 | 锚点 1 次；node --check 通过 |
| B-L3 `fo.load` 不比对 PNG 尺寸 | 修了 | 比对 PNG 实际尺寸与 meta（不符抛错，旧：静默混入 NaN 高程），`scale` 须 >0，`vo` 构造器的 `setAirports` 空 `catch` 改为记日志 | 锚点 1 次；node --check 通过 |
| B-S1 `Dp()` 在 file:// 错误时一律提示 WebGL2 | 修了 | `file://` 错误时显示双击提示（改用 `start-local.bat` 或 `python3 -m http.server 8080`） | 锚点 1 次；node --check 通过 |
| B-S2 看门狗/README 过时说法 | 修了 | 看门狗注释与 README 的 ES 模块/8 秒/`.js` MIME 过时说法已同步（看门狗阈值实为 15 秒；README 另补 macOS/Linux 的 python 命令） | 锚点 1 次；文件已改 |
| B-S3 `serve.ps1` 非 GET 返回 200+index.html | 修了（部分） | 非 GET 返回 405（HEAD 只回头不带 body），MIME 表补 `.webp/.avif/.woff/.woff2/.mp3/.wav`；单线程串行未修（需 runspace/线程重写，风险高，低严重度） | 锚点 1 次；文件已改 |
| B-S4 `start-local.bat` 回显硬编码端口、不转发 `-Port` | 修了 | 接受第 1 个参数作端口并转发 `-Port`，回显请求端口并说明被占时以 `serve.ps1` 打印的实际 URL 为准；优先用 Windows PowerShell 5.1、无则回落 `pwsh` | 锚点 1 次；文件已改 |
| B-S5 `DEPLOY.md` 未注明 cd 目录 | 修了 | python 命令前注明须先 `cd src/` | 锚点 1 次；文件已改 |

## 第一轮遗留部分修项（1-3、2-8、SPD 灯）

本次未再单独处理：1-3 满副翼滚转、2-8 AP 断开跳变、SPD 灯在第一轮已列为部分修，本轮三份扫查未覆盖其新证据；其中 2-8 的 AP 断开跳变与 L1/L4 的 AP 速度/高度环重写有关联——L1 加入高度积分项后，AP 断开时积分项不再作用于手动飞行，跳变来源之一已随 L1 消除，但未做针对性的断开瞬间姿态/油门平滑，仍列为部分修，需浏览器实飞确认。

## 第三轮未修 / 部分修清单

| 项 | 原因 |
|---|---|
| L12 VOR 调谐/CDI | 无 VOR 调谐旋钮与 CDI，接通等于新做一套功能，超出补丁范围 |
| E4 法线接缝、E5 T 型裂缝、E7 逐帧小额分配、P3 每帧分配 | 均需跨函数/跨瓦片重构，低严重度、无安全小补丁 |
| W4 antialias 档位切换 | 需重建 WebGL 上下文才能改，未动 |
| B-S3 `serve.ps1` 单线程串行 | 需 runspace/线程重写，风险高，低严重度 |
| B-D6 杂项数据 | 无功能影响、无可靠修正来源 |
| S7 子项 4（legacy volume `"abc"`→NaN） | 审计本身注明无实际影响（`St.setVolume` 与 `Cg()` 均有 `Number.isFinite` 守卫） |
| B-L1 字节比对 | 需额外请求，manifest 字节由补丁脚本写盘时重算 |
| 2-8 AP 断开跳变（第一轮遗留） | 仅随 L1 积分项间接缓解，未做断开瞬间平滑，需实飞确认 |
| 浏览器实飞验证 | 仍未做（无 live-browser 工具）；建议打包前实飞：ZBAA 起降、AP 9000m 巡航保高、APPR 截获下滑道、NZSP 出生、EFPR/MDLR 不可选、暂停/坠毁音效、切后台保留落地结算屏 |

# 第四轮（2026-11-28）—— 着陆 / 刹车修复（用户实测反馈：“不能降落，刹车要真的能刹车”）

本轮只改 `src/index.html`（29 处精确替换，全部计数=1）与 `src/css/app.css`（5 处）。改后 `index.html` 808,829 B（v3 为 808,106 B）。两 `<script>` 块 `node --check` 均通过；本地 `python3 -m http.server` 下 14 个文件（`index.html`、`css/app.css`、6 个文档/脚本、6 个 `assets/` 数据与地形文件）`curl` 全部 HTTP 200。飞行模型复测用调查脚本 `/tmp/land/`（`extract.py` 从当前文件重抽模型 + `sim.js`–`sim7.js`、`sim_verify.js`、`stallmargin.js`）与第二轮起飞回归 `/tmp/sim/run2.js`。

## 第四轮逐项

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| 1 落地结算屏吃掉 Space（刹车失灵） | 修了 | 选暂停方案：`showLanded` 内 `ee.paused=!0` 并 toast“已暂停滑跑，按 Esc 继续滑行刹车”；Esc 键与“继续滑行”（taxi）分支均 `hideLanded(),ee.paused=!1`。`ee.paused` 是主循环冻结开关（`lp.setPaused` 只改 UI 标志，不用它）。与 S5 无冲突：切后台自动暂停分支已在 `_landingOpen` 时跳过 | 刹车本身从未坏（sim.js：刹车减速度 C172 5.55、A320 6.58、F-16 7.61 m/s²）；sim6 刹车活着时 A320 130kt 接地后 **344m/10.4s** 停稳、C172 55kt **72m/5.1s**；刹车被吞时 A320 滚 **4382m/120s 仍剩 35.3kt**、C172 866m/80.1s。UI 暂停/恢复路径为代码核对（落地屏出现即冻结，Esc/继续滑行恢复后 Space 重新到达刹车），未做浏览器真机按键测试 |
| 2 起飞保持迎角下限 0.14 rad 在着陆时生效（C172 飘在 10m 落不下去） | 修了 | `_updateAttitude` 的迎角下限拆开：起飞后 5 秒内仍 `Math.max(u,.14)`；着陆阶段（`agl<100 && velUp<0`）改用 `Math.max(u,.08)`。低空俯仰稳定性 `×0.35`（`airborneTime<5\|\|agl<100`）**保留**——试打证明单把 0.14 下限清零会让 A320/F-16 在进近中拉不起机头（满杆仍 10.8 m/s 撞地），因为杆力矩顶不过配平弹簧；0.08 是扫值 0.00/0.05/0.08/0.10/0.11 后选的折中（0.05 时 A320 无拉平仍 4.09 m/s 撞地；0.10/0.11 时 C172 拉平浮空更严重） | 任务标准验证 `sim_verify.js`（3° 下滑、速度保持、10 米拉平到 -1.0 m/s、120 秒内）：**C172 58kt t=95.5s 接地 1.01 m/s、A320 140kt t=35.7s 接地 1.21 m/s、F-16 165kt t=31.5s 接地 1.20 m/s**。拉平 15m/8m 交叉检查三机型全部接地（0.65–2.85 m/s）。原代码下 C172 在 sim2/sim4/sim5 窗口内全部落不下去（飘在 9–14m） |
| 2 回归：第二轮起飞保持不得破坏 | 未破坏 | 起飞段（`airborneTime<5`）的 0.14 下限与 `×0.35` 稳定性原样保留 | `/tmp/sim/run2.js` 重抽当前模型：C172 松杆 0.5s/1s 后 +5s 高度 7.0/10.2m（第二轮为 9.9/13.8m，略低但同为健康爬升），6 个起飞用例最低高度 0.1m、无重着陆、无坠毁；从不拉杆（G）仍不起飞 |
| 3 重着陆阈值 | 修了 | `landingRateRunway`：C172 3→**3.5**、A320 3.2→**3.8**、F-16 4.2→**4.5** m/s | A320 无拉平 140kt 接地 3.67 m/s＜3.8 落地（旧阈值 3.2 下 3.27 m/s 即判坠毁）；F-16 无拉平 165kt 接地 5.49 m/s＞4.5 仍判重着陆（正确——真的是重着陆，且进近中曾失速）。C172 失速边缘：P 循环拉平在 58/55/52/50/48kt 全部接地（0.97–1.44 m/s），最低 IAS 44–54kt，全程无失速告警，余量充足 |
| 4 接地弹跳复飞 | 修了 | 接地分支记 `n._landedAt=n.time`；地面起飞条件加 `n.time-(n._landedAt\|\|-1e9)>4`，接地后 4 秒内不起飞 | sim3/sim4 的 `TAKEOFF-AGAIN` 计数 **0**（原代码 F-16 C3 接地同一时刻又离地，153kt）。D3：A320 接地后按住 S，俯仰 5.7°→7.7°→6.3°，5 秒内始终在地面（`gnd=true, alt=0.0`），速度 140→74kt，未复飞 |
| 5 刹车输入抢占（AP 与按键板） | 修了 | AP 融合 `Object.assign({},e,i)` 后恢复 `t.brake=e.brake,t.speedBrake=e.speedBrake,t.yaw=e.yaw`（AP 的 `l_()` 从不设 yaw，故无飞行员输入时结果与原来完全一致，AP 行为不变）；`_onKeysLegendKey` 只在 Enter 时拦截，Space 放行给刹车（焦点在按键板上按 Space 仍能刹车） | 代码核对（两处锚点各 1 次）；AP 不覆盖刹车的语义由 `l_()` 输出不含 brake/yaw 保证。浏览器真机按键未测 |
| 6 接地后自动减速板 + 反推 | 修了 | A320/F-16：`_sbAuto`——接地后 60 秒内、地速＞10kt 自动放出减速板（`spoilers` 经 `Kc` 在约 1.2 秒内张满）；新增 `reverse` 输入（`_readInput`、`_cmd`、`fh._out`、全局 `wn`）：接地后、发动机开、有油时 `li=-2*rt`（约 -2 m/s²）；`hasReverse:!0` 只给 A320/F-16，C172 为 `!1`。触发：按住 X，或 Ctrl+油门≤0（反推卡位）；帮助表与按键板“更多”区已写明 X 的含义 | sim7：减速板 A320/F-16 接地 1 秒后 `spoilers=0.85`（C172 为 0，无减速板）；刹车+反推首 3 秒减速度 A320 6.62→**8.59**（+1.97）、F-16 7.65→**9.63**（+1.98）m/s²；刹停距离 A320 403→**307m**、F-16 483→**381m**，均不劣于原表（C172 71m、A320 395m、F-16 477m）；C172 按反推与只刹车完全相同（72m），反推为空操作 |
| 7 HUD 右上角面板在 1280 宽下被裁切 | 修了 | 根因：flex/grid 子项默认 `min-width:auto` 顶破了 `.hud-row b` 的 `text-overflow:ellipsis`。`css/app.css`：`.hud-row`、`.hud-row b`、`.hud-nav`、`.hud-sys` 加 `min-width:0`，`.hud-tr` 加 `max-width:calc(100vw - 2*var(--pad) - safe-area)` | 真机浏览器（Chrome for Testing 141 + swiftshader，本地 8931 端口，1280×800）实飞截图 `r4-hud-1280.png`：`.hud-tr` 右缘 1266（视口 1280，距右 14px）、`.hud-nav` 宽 248=容器宽、页面无横向溢出（`docScrollW=1280`），机场名“ZBAA · Beijing Capital Inter…”带省略号正常截断，面板内油门/燃油/襟翼/起落架/刹车/减速板各行完整可见，无 `pageerror` |

## 第四轮未修 / 残留

| 项 | 原因 / 现状 |
|---|---|
| F-16 固定俯仰拉平（sim3 C3，12m 起固定 +0.5） | 接地 5.33 m/s＞4.5 判坠毁；原代码为接地 3.58 m/s 后同一时刻弹跳复飞——弹跳已修，但固定杆量拉平本身对 F-16 偏晚/偏弱。P 循环拉平（15m/8m）可正常接地 2.85/1.69 m/s，属压力测试用例，未再调模型 |
| C172 sim5 E 固定俯仰拉平 + 全程保速（10m 起固定 +0.3） | 58kt/55kt 仍飘在 5–7m（原代码同样落不下去）；P 循环拉平可正常接地（95.5s，1.01 m/s）。固定杆量 + 保速在轻型机上本就会飘（真机拉平后也需松杆），未再调模型 |
| D2 暴雨扰动 run2 | 约 130 秒接地，略超 120 秒窗口；其余 2 次 96.7/118.3 秒 |
| F-16 无拉平 165kt | 5.49 m/s 判重着陆；原代码 5.13 m/s 同样判坠毁，无拉平着陆本来就该重，阈值未再放宽 |
| 1、5 的浏览器真机按键验证 | 落地屏暂停/恢复、Esc、Space 刹车、AP 不抢刹车均为代码核对 + 模型仿真，未在浏览器里实际按键走一遍；建议打包前实飞：ZBAA 起降全程、落地后按 Space 刹车、落地屏按 Esc 继续滑行、AP 接通时按 Space |
| 浏览器实飞着陆 | 仍未完整做过（本轮只在真机浏览器里飞到跑道上并截了 HUD 图，着陆段仍以 Node 仿真验证）；第三轮清单里的实飞建议依然有效 |

## 第五轮（着陆：去掉重着陆判定）

用户要求：去掉重着陆，不然真的没法降落。

| 项 | 状态 | 改了哪里 | 怎么验证 |
|---|---|---|---|
| 重着陆坠毁判定 | 去掉 | `index.html` `_landingFailure`（偏移约 592072）：`return t>a?`hard landing (${t.toFixed(1)} m/s)`:""` 改为直接 `return""`，并注 `R5`。下沉率不再触发坠毁；接地评分（`h_()`，150 fpm 以下满分）仍按接地速度打分，不受影响 | 从当前文件重抽 `So`/`Xc` 仿真（`/tmp/land/sim2.js`，无拉平 3° 直接接地）：A320 140kt 接地 3.67 m/s 落地（旧阈值 3.8 下本就落地，作对照）；F-16 165kt 接地 **5.49 m/s 落地**（旧阈值 4.5 下判坠毁，现不再坠毁）。C172 正常拉平（sim5）92.2s 接地 1.46 m/s |
| 其他接地失败判定 | 保留 | 地形撞击、水面着陆、无前向速度、坡度过大、起落架未放、过大坡度、机头下冲、失速接地仍按原逻辑判坠毁；只去掉“下沉率过大”这一条 | 代码核对：`_landingFailure` 其余 return 分支未动 |

残留：C172 固定杆量（+0.3）+全程保速仍会在 5–7m 飘（第四轮已知残留，正常拉平操作可落地）；浏览器实飞着陆仍未做。
