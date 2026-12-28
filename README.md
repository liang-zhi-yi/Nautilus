# Nautilus · B-03 压载控制舱

第一人称潜艇场景样板，使用 Godot 4.7 稳定版和 Blender 5.2 LTS 制作。

## 运行

用 Godot 4.7 导入本仓库的 [game/project.godot](game/project.godot)，等待首次导入完成，按 F5 运行。
游戏直接使用随仓库提供的 [game/cabin.glb](game/cabin.glb)、贴图和环境音，运行时无需 Blender。
[game/export_presets.cfg](game/export_presets.cfg) 现包含 Windows、macOS（universal，输出 `../Nautilus-macOS.zip`，已关闭 codesign/notarization）与 Linux（x86_64，输出 `../Nautilus-Linux.x86_64`）三端预设。macOS/Linux 的自定义模板留空以使用已安装的官方导出模板；Windows 可自行在本机放置匹配版本的 `work/template.exe`，或清空自定义模板路径改用官方模板。本机未安装导出模板时无法直接产出安装包，详见 [docs/ROADMAP.md](docs/ROADMAP.md)。

### 操作

- `WASD` 行走，鼠标环视，右键近看，`Shift` 快走。
- `C` 播放或退出运镜；运镜期间 `Space`、`Esc` 也可退出，`M` 切静音、`F11` 切全屏不会打断运镜。
- `L` 切换照明，`F` 开关手电，`M` 静音，`P` 循环切换三档画质（`极致（默认）` → `高` → `性能（低分辨率）`，默认为原视觉基线），`F11` 全屏，`Tab` 释放鼠标。
- `E` 与准星指向的交互点互动（压载日志、阀门、配电箱、舱门等）；`R` 在完成排压演练后重置全部状态与压差。
- `Esc` 为两段式“返回或退出”：简报卡打开时优先关闭卡片；运镜中退出运镜；鼠标已捕获时释放鼠标并在 HUD 提示“按 Esc 再次退出 / 点击继续漫游”；鼠标未捕获时再次按 `Esc` 干净退出游戏。点击鼠标可重新捕获视角。
- 正常游玩时显示轻量 HUD：左下角操作提示、中心准星小点、状态切换时的短时 toast；所有命令行预览模式（`check`/`shots`/`bench`/`highbench`/`lowbench`/`diegeticbench`/`reel`）下 HUD 完全隐藏。各动作的按键绑定定义在 [game/project.godot](game/project.godot) 的 `[input]` 段，详表见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。

### B-03 压载紧急排压演练

初始压差为 `5.22 MPa`，超过 `B-03` 舱门最大允许压差 `4.20 MPa`。准星指向交互点时准星高亮并在下方显示 `[E] ...` 提示，右上角 HUD 显示当前压差（超标橙色 / ≤4.20 青绿）与当前目标：

1. 阅读左舷 `BALLAST LOG`（`01:47 0522 !!`），确认超压异常并打开简报卡。
2. 关闭隔离右舷近入口的 `V-03 OXYGEN` 阀。
3. 开启右舷中部的 `V-04 BALLAST` 阀泄压：压差 `5.22 → 4.62 MPa`。
4. 执行右舷近舱门的 `V-05 PURGE` 吹除：压差 `4.62 → 3.68 MPa`，进入安全区。
5. 确认前舱壁 `SYS` 配电箱就绪复位。
6. 解锁 `B-03` 气密舱门，进入完成态；按 `R` 可重置全部状态与压差重新体验。

可选互动：`INTERCOM`（值班简报）、`SONAR`（舱外读数）、`B-02` 后舱门（气密隔离检视），不推进或破坏主线。未按规程操作会给出规程提示且不损坏状态；已完成的日志/阀门重复交互会说明当前状态。简报卡为非阻断侧边卡片，按 `E` 或 `Esc` 关闭（`Esc` 优先关卡片，不会同时释放鼠标或退出）。

### 方向 A：舱内物理级声光反馈（Diegetic）与方向 C 接口

方向 A 分三个独立切片实现，默认 CLI/`preview` 下冻结以保持基线画面零漂移：

1. **声场 / 静音 / 雷达同步（Slice 1）**：运行时 `Nautilus` audio bus 统一承载 `hull.ogg`、交互 SFX 与 4 个 16kHz 内存合成层（3.2s 船体应力循环、1.2s V-04 泄压、2.0s V-05 吹除、0.7s 声纳 ping）；`M` 同时切 bus mute 与既有 `stream_paused`（统一静音）；`diegetic_controller.gd` 以 CPU `radar_phase` 驱动 `radar.gdshader` 扫线并回绕触发 ping；`diegeticbench` 可单独测真实叠加开销。
2. **全舱灯光与 `Glow*` 编排（Slice 2）**：`cabin_lighting.gd` 按压差/警报/脉冲调制应急灯、下排红橙灯、扫灯变频、工作灯、前舱冷光、`GlowGreen`/`GlowCool`，`alarm=0` 且 `purge=0` 时精确回归基线；`L` 键覆盖范围、基础能量与 `shots/red.png` 语义保持不变，不写 `visible`/阴影/SSR/体积雾/环境光。
3. **表面 / 流体 / 胶片联动（Slice 3）**：`ocean.gdshader` 的 `purge_turbulence`（泄压/吹除海水扰动与气泡）、`metal.gdshader` 的 `deck_alarm`（仅甲板/条纹 `CLEARCOAT`/`EMISSION` 微脉动）、`film.gdshader` 的 `alarm_vignette`（极微弱红橙边缘暗角）；三个 uniform 默认 `0.0` 时整段跳过，输出与旧基线严格等价，零额外纹理采样。

**方向 C（未来 Blender 拆件）预留接口**：`interaction_controller.gd` 提供 `signal interacted(spot_id, changed)` 与空注册表 `interactable_visuals: Dictionary`；`diegetic_controller.gd` 提供 `signal mission_reset()` 及公开可读的 `alarm_level`/`pressure_norm`/`vent_pulse`/`purge_pulse`/`purge_turbulence`/`deck_alarm`/`alarm_vignette`/`radar_phase`/`sonar_ping`。拆件网格约定命名为 `Valve_V03_Wheel`、`Valve_V04_Wheel`、`Valve_V05_Wheel`、`Hatch_B03_Wheel`、`SysBulb_Green`/`SysBulb_Amber`/`SysBulb_Red`；既有 9 个交互 ID、坐标、层 2 `Area3D` 与射线层、`Glow*`/`Radar`/`Ocean`/`Metal`/`GaugeGlass` 材质 tag 保持不变。详见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) 的 Diegetic 与 Shader 章节。

## 开发者命令行工具

首次迁移或资源变更后先导入：

~~~sh
godot --headless --path game --import
~~~

以下命令在仓库根目录执行。`--` 之后是传给游戏脚本的用户参数，脚本按**不带前导 `-`** 的名字匹配：

| 命令 | 作用 |
|---|---|
| `godot --headless --path game -- check` | 无头自检：输出 4 行 `check <方向> <坐标>` 与 `checks failed <n>`，进程退出码等于失败数 `n`（通过为 0），同时覆盖碰撞、输入、运镜与 HUD 隐藏断言。 |
| `godot --path game -- shots` | 依次渲染 7 个固定机位并保存 PNG 到 `$NAUT_SHOTS`，每张输出 `captured <name> <fps>`。 |
| `godot --path game -- bench` | 使用 `ULTRA`（默认）预设进行约 6.5 秒自动漫游采样，输出 `BENCH (<宽>, <高>) avgFPS <v> p95ms <v> tris <v>`（此前另有一行 `PRESET <NAME>`）。 |
| `godot --path game -- highbench` | 使用 `HIGH` 预设执行同样的基准测试（关闭 SSR 与全部灯阴影，保留体积雾、TAA 与 1600 目标宽度，详见下方画质预设）。 |
| `godot --path game -- lowbench` | 使用 `LOW` 预设执行同样的基准测试（关闭 SSR、体积雾、TAA、全部灯阴影与 DOF，3D 目标宽度 960）。 |
| `godot --path game -- diegeticbench` | 使用 `ULTRA` 预设执行同样的基准测试，但显式启用 diegetic 逻辑（灯光编排、雷达相位/ping、`ocean`/`metal`/`film` 联动）；仍禁用 HUD 与新音频层，用于配对 `bench` 评估方向 A 开销。 |
| `godot --path game -- reel` | 运镜录制模式：镜头巡游 20 秒后自动退出。 |

画质预设与 `P` 键循环（默认 `ULTRA`，与基线画面一致）：

- `ULTRA`（默认启动 / `bench`）：SSR、体积雾、TAA、原始 2 盏灯阴影（主后顶 Omni + 手电 Spot）全开；3D 目标宽度 1600；允许右键/运镜 DOF。
- `HIGH`（`highbench` / 按 `P` 一次）：关闭 SSR 与全部灯阴影；保留体积雾、TAA、SSAO、Glow、ReflectionProbe、Film、全部 31 盏可见灯；目标宽度 1600；允许 DOF。
- `LOW`（`lowbench` / 再按 `P` 一次）：关闭 SSR、体积雾、TAA、全部灯阴影与 DOF；保留 SSAO、Glow、ReflectionProbe、Film、全部灯光数量；3D 目标宽度 960（1600×900 下内部约 960×540）。

- **参数不能带前导横线**：写成 `-- --check` 时用户参数是 `["--check"]`，不会命中任何模式，游戏会按正常交互启动并在无头环境中挂起（看起来像卡死）。`shots`/`bench`/`highbench`/`lowbench`/`diegeticbench`/`reel` 同理。
- **`NAUT_SHOTS` 行为**：`shots` 使用该环境变量作为输出目录。未设置、或路径无法创建时会打印清晰错误并以退出码 1 结束；若该路径已存在且是普通文件，会在创建目录前直接报错说明“是普通文件而不是目录”（不会再出现误导性的 `(error 0)`），不修改原文件内容；目录不存在（含多级嵌套）会自动创建；运行中写 PNG 失败也会报错并计入非零退出码。
- 所有命令行模式都会禁用输入并隐藏 HUD；退出时统一先停止音频并等待 2 次 `AudioServer` mix 周期释放播放实例，因此 `check` 的实时耗时会略高于纯逻辑自检（约 0.5 秒量级）。

## 项目结构

- 入口场景为 [game/main.tscn](game/main.tscn)，入口脚本为 [game/scripts/main.gd](game/scripts/main.gd)。
- 运行时代码位于 [game/scripts/](game/scripts/)：`main.gd`、`quality.gd`（三档画质预设集中配置）、`mission_state.gd`（B-03 排压纯状态机）、`interactable.gd`（Area3D 交互热区）、`interaction_controller.gd`（交互射线、9 个交互点、程序化音效与方向 C 信号/注册表）、`cabin_materials.gd`（含 `glow_materials`/`radar_material`/`ocean_material`/`metal_materials`/`deck_metal_materials`）、`cabin_lighting.gd`（含 `film_material` 与压差灯光编排）、`cabin_collisions.gd`、`player_controller.gd`、`camera_reel.gd`、`audio_controller.gd`（`Nautilus` bus 与 4 个内存层）、`diegetic_controller.gd`（方向 A 声光编排与方向 C 状态接口）、`debug_tools.gd`、`hud.gd`。
- 模块职责、节点树、启动顺序、`InputMap` 与状态机、Shader uniform 镜像规则见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。
- 分支状态、后续路线图、多人协作与文件锁定约定见 [docs/ROADMAP.md](docs/ROADMAP.md)。

## 用 Git Worktree 协作

获得私有仓库读取权限后，在希望存放工程的父目录执行下列命令。可以把 feature/cabin 替换为自己的功能分支名。

~~~sh
git clone https://github.com/liang-zhi-yi/Nautilus.git
cd Nautilus
git fetch origin
git worktree add --no-track -b feature/cabin ../Nautilus-cabin origin/dev
cd ../Nautilus-cabin
~~~

在新工作树打开 game/project.godot。提交后，有写入权限的协作者可执行以下命令并向 dev 发起合并请求。main 保留稳定版本。

~~~sh
git push -u origin feature/cabin
~~~

分支命名、修改边界、提交前自测与资产锁定规则见 [docs/ROADMAP.md](docs/ROADMAP.md)。当前协作权限进度见 [Issue #1](https://github.com/liang-zhi-yi/Nautilus/issues/1)（`@Komorebi-GZM` 的写权限申请尚待仓库维护者处理，授权前只做本地提交、不推送）。

## 资产与已知限制

- [Pressure.blend](Pressure.blend) 是可编辑场景，修改几何后请同步导出 [game/cabin.glb](game/cabin.glb)。两种二进制文件都不便合并，请先协调编辑时间并禁止并行修改；`Pressure.blend`、`game/cabin.glb` 与金属贴图（`game/metal_plate*.jpg`，合计约 41 MB）当前**未启用 Git LFS**（[.gitattributes](.gitattributes) 仅声明 `binary`），LFS 评估与锁定约定见 [docs/ROADMAP.md](docs/ROADMAP.md)。
- [work/build.py](work/build.py) 与 [work/finish.py](work/finish.py) 用于从头生成几何，实际重跑仍需要 Blender 5.2 LTS。`build.py` 的字体加载已支持跨平台：优先读取环境变量 `NAUT_FONT_DISPLAY` / `NAUT_FONT_MONO`，否则按平台优先级探测候选字体（Windows：Impact / Consolas Bold；macOS：Impact / Arial Bold / Menlo / SF Mono；Linux：DejaVu Sans Condensed Bold / Liberation Sans Bold / DejaVu Sans Mono Bold 等），全部找不到时打印提示并回退 Blender 内置默认字体。运行生成器会覆盖 `Pressure.blend` 与 `game/cabin.glb`，请先提交手工修改并确认已拿到资产锁。
- 金属贴图来自 Poly Haven 的 [Metal Plate](https://polyhaven.com/a/metal_plate) 和 [Metal Plate 02](https://polyhaven.com/a/metal_plate_02)，使用 [CC0](https://polyhaven.com/license)。
- `game/hull.ogg` 为 Sound 生成并经过均衡、增益和循环处理的环境音。
- 当前已知限制：GUI（Metal）退出时仍会出现基线既有的 `WARNING: 7 RIDs of type "Texture" were leaked.` 告警。该告警已定位为 Godot 4.7.2 引擎级 `ReflectionProbe` / `ReflectionAtlas` 退出清理缺失：RD 后端在 `LightStorage::_reflection_atlas_clear()` 泄漏 6 个 cubemap `color_views` + 1 个 `color_buffer`，共 7 个 Texture RID（Metal Forward+/Mobile、Vulkan Forward+ 复现，OpenGL3 Compatibility 不复现）；仅在退出时打印 WARNING，退出码仍为 0，不影响运行帧循环，多探针或重复创建销毁固定为 7 个不累计。上游跟踪 [godotengine/godot#122498](https://github.com/godotengine/godot/issues/122498)，修复 PR [#124743](https://github.com/godotengine/godot/pull/124743) 目标 Godot 4.8（当前 4.7.2.stable 不含）；项目侧不删除 `ReflectionProbe` 或改 `UPDATE_ALWAYS` 绕过，升级到含修复的 Godot 4.8+ 后自然消除。三端导出预设虽已配置，但官方导出模板未入版本库（需本机安装匹配的 Godot 4.7 模板，Windows 仍可选用未入库的 `work/template.exe`）；`L` 键目前只切换部分灯组（主灯、应急灯、冷光与环境光），扫灯/工作灯/舷窗 rim 灯保持常亮，详见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。
- Godot 采用 MIT 许可，见 [许可文本](work/GODOT-LICENSE.txt) 和 [第三方许可清单](https://github.com/godotengine/godot/blob/4.7-stable/COPYRIGHT.txt)。
