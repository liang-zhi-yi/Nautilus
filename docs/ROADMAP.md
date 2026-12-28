# 路线图与协作规范

本文记录当前分支进展、后续阶段规划与多人协作约定。运行时结构、输入/Shader 约定见 [ARCHITECTURE.md](ARCHITECTURE.md)。

## 当前分支栈与状态

以下为基于 `origin/dev` 的本地提交栈（**尚未合并或推送**；`main` 保留稳定版本）：

| 分支 / 引用 | 提交 | 状态与内容 |
|---|---|---|
| `main` / `origin/dev` | `d4b3f95` | 最新主线：合并 PR #2（B-03 压载排压玩法，`685e25f`）后的稳定基线；此前功能分支（refactor/input-hud/shaders-polish/docs/export/gameplay）均已随 PR 合入。 |
| `feature/refactor-scenes` | `331130e` | `walk.gd` 拆分为 `game/scripts/` 模块、退出泄漏初版修复、`NAUT_SHOTS` 校验；待测试 Agent A/B 验收。注意：其 0.25 秒固定音频排空在并发或高负载下会偶发泄漏，已由 `feature/input-hud` 的“等待 2 次 AudioServer mix 周期”方案修复，合并时勿回退。 |
| `feature/input-hud` | `c6414f2` | 15 个 `InputMap` 动作、运镜防误触、两段式 `Esc`、HUD（所有 preview/CLI 模式隐藏）、2 次 `AudioServer` mix 周期音频排空加固；单进程与 8 并发 `check` 均 0 泄漏。 |
| `feature/shaders-polish` | `41fce51` | 清理死变量（`damp`/`fresnel`/`p`）、舷窗/雷达/甲板坐标 uniform 参数化、移除 `Radar` 上无效的 `grime` 绑定；`--fixed-fps 60` 截图 A/B 逐像素验证零视觉变化。 |
| `feature/docs-roadmap` | `1abb2ac` | 更新 [README.md](../README.md)，新增本文档与 [ARCHITECTURE.md](ARCHITECTURE.md)。 |
| `feature/perf-tuning` | `930d6f2` | 三档画质预设（默认 `ULTRA` 保持原视觉基线；`HIGH` 关 SSR + 全灯阴影；`LOW` 再关体积雾/TAA、目标宽度 960、关 DOF）、`P` 循环切换与 toast、`highbench` CLI、`verify()` 阴影恢复/切档断言；已完成本地提交，待测试 Agent 验收。 |
| `feature/export-crossplatform` | `152d14f` | 新增 macOS / Linux 导出预设（官方模板、关闭 macOS 签名/公证）、`work/build.py` 跨平台字体回退（环境变量/候选路径/Blender 内置回退）、`NAUT_SHOTS` 普通文件清晰报错（`b567499`）；补充 Godot 4.7.2 ReflectionAtlas `7 Texture RIDs` 根因文档（`152d14f`）；待测试 Agent 验收。 |
| `feature/gameplay-b03` | `685e25f` | B-03 压载紧急排压玩法（已随 PR #2 合入 `main`/`d4b3f95`）：`mission_state.gd`、9 个层 2 `Area3D` 交互热区 + 2.8m 射线、HUD 提示/压差条/简报卡、程序化 WAV 交互音效、`interact`(E)/`reset_mission`(R)（共 17 动作）、完整 `verify()` 断言。 |
| `feature/diegetic-feedback` | `64b8027` | 方向 A Slice 1（PR #4，保持冻结）：`Nautilus` audio bus + 统一 `M` 静音、4 个内存 WAV 层（stress/vent/purge/ping）、`diegetic_controller` 压力/雷达相位与 ping、`radar_phase`/`sonar_ping` 默认等价 uniform、`diegeticbench` CLI、verify 静默断言。 |
| `feature/diegetic-slice2` | `70992a4` | 方向 A Slice 2（PR #5 已通过验收）：`Glow*` 材质引用暴露、`cabin_lighting` 压差/警报/脉冲编排、`diegetic_controller` alarm/purge 包络与 QA 小修、verify 模拟 active 断言；`diegeticbench` 同时联动灯光。 |
| `feature/diegetic-slice3` | 本分支（基于 `70992a4`） | 方向 A 收官 Slice 3：`ocean` `purge_turbulence`、`metal` `deck_alarm`、`film` `alarm_vignette` 默认 `0.0` 等价联动（由 `vent_pulse`/`purge_pulse`/`alarm_level` 经脏值阈值驱动）；方向 C 预留 `interacted`/`mission_reset` 信号、`interactable_visuals` 空注册表与公开状态字段；README/ARCH/ROADMAP 记录三切片与 `Valve_*_Wheel`/`SysBulb_*` 命名约定。 |

提交链：`… → d4b3f95 (main, 含 PR #2) → 64b8027 (Slice 1) → 70992a4 (Slice 2) → feature/diegetic-slice3`。方向 A 三个切片（声场/静音/雷达同步、灯光/`Glow*`、Shader 表面联动）至此完整；`diegeticbench` 在保持 HUD 与新音频层禁用的前提下激活完整 Slice 1+2+3 逻辑，用于配对 `bench` 验证性能红线（`tris==408062.0`，Δavgms ≤ +0.50 ms）。

## 后续阶段与模块归属

明确文件归属，避免多条分支在同一批文件上冲突。

### 1. `feature/perf-tuning`（已实现，待测试 Agent 验收）

- **依据**：测试 Agent 的 `ABLATION.md`（安静门控 control = 46.11 FPS / 21.69 ms）：`scale 0.8`、`31→3` 灯、关阴影、关 SSR、TAA、ReflectionProbe 为有效收益项；`metal_std`（视觉降级大）、关 `film`（观感损失大）与 `ocean`/`radar`/`glass` 替换、`cullback` 不采用或收益过低。
- **实现**：`game/scripts/quality.gd` 集中定义三档预设（`ULTRA` 默认 / `HIGH` / `LOW`），`cabin_lighting.gd` 的 `apply_quality()` 管理 SSR/体积雾与原始阴影灯集合恢复，`player_controller.gd` 管理 TAA/目标宽度/DOF，`main.gd` 用 `P` 三档循环并提供 `bench`（ULTRA）/`highbench`（HIGH）/`lowbench`（LOW），`debug_tools.gd` 增加 `PRESET` 输出与切档/阴影恢复断言。精确配置表与阴影防误开逻辑见 [ARCHITECTURE.md](ARCHITECTURE.md)。
- **实测（Apple M2 / Metal 4.0 / Forward+ / 1600×900，`--disable-vsync` 本地单轮）**：`ULTRA` 46.2 FPS / p95 23.6 ms；`HIGH` 61.0 FPS / p95 18.0 ms；`LOW` 109.4 FPS / p95 18.8 ms；三档 `tris` 均为 408,062.0，`avgFPS` 单调提升，超过原定目标（normal ≥ 30、low ≥ 55–60 FPS）。最终数据以测试 Agent 同机同轮验收为准。
- **涉及文件**：`game/scripts/quality.gd`（新增）、`main.gd`、`cabin_lighting.gd`、`player_controller.gd`、`debug_tools.gd`、`README.md`、`docs/ARCHITECTURE.md`、`docs/ROADMAP.md`；未改 `*.gdshader`、`project.godot`、`InputMap` 或资产。
- **约束**：不删除/减少任何灯光，不改 `*.gdshader`、`cull_mode`，不关 Film；默认 `ULTRA` 保持基线视觉；与核心玩法分支避免并行修改 `main.gd`/`project.godot` 等共享文件；后续优化须同机同轮记录 `bench`/`highbench`/`lowbench`/`tris`。

### 2. `feature/export-crossplatform`（已实现，待测试 Agent 验收）

- **导出预设**：[game/export_presets.cfg](../game/export_presets.cfg) 保留既有 `[preset.0]` Windows 预设不动，新增 `[preset.1]` macOS（`platform="macOS"`、`export_path="../Nautilus-macOS.zip"`、`binary_format/architecture="universal"`、`codesign/codesign=0`、`notarization/notarization=0`，自定义模板留空使用官方模板）与 `[preset.2]` Linux（`platform="Linux"`、`export_path="../Nautilus-Linux.x86_64"`、`binary_format/architecture="x86_64"`，自定义模板留空使用官方模板）。`--headless --path game --import` 无报错，`--export-release "macOS"/"Linux"/"Windows"` 均能识别预设；当前本机 `export_templates/` 为空，仅报模板缺失，实际打包需安装匹配的 Godot 4.7 官方模板。详见 [ARCHITECTURE.md](ARCHITECTURE.md)。
- **Blender 生成器跨平台**：[work/build.py](../work/build.py) 字体加载改为 `_load_font(env_var, candidates, label)`：优先 `NAUT_FONT_DISPLAY`/`NAUT_FONT_MONO` 环境变量，其次按平台优先级探测候选字体（Windows Impact/Consolas Bold；macOS Impact/Arial Bold/Menlo/SF Mono；Linux DejaVu Sans Condensed Bold/Liberation Sans Bold/DejaVu Sans Mono Bold 等），全部找不到时打印提示并返回 `None`，由 `label()` 的 `d.font = f or font` 回退 Blender 内置默认字体。未改动任何几何生成逻辑与 `work/finish.py`；已通过 `py_compile` 与 AST/mock 单元测试覆盖环境变量优先、候选探测、加载失败继续与全缺失回退。实际重跑仍需 Blender 5.2 LTS。
- **`NAUT_SHOTS` 普通文件报错**：[debug_tools.gd](../game/scripts/debug_tools.gd) 在调用 `make_dir_recursive_absolute()` 前检查 `FileAccess.file_exists(path)`，若目标是普通文件直接打印「is a regular file, not a directory」并 `exit 1`，不再出现误导性的 `(error 0)`，且不改动原文件内容；已有目录跳过创建，不存在则递归创建，创建失败仍输出真实 `dir_error`。
- **涉及文件**：`game/export_presets.cfg`、`work/build.py`、`game/scripts/debug_tools.gd`、`README.md`、`docs/ARCHITECTURE.md`、`docs/ROADMAP.md`。未修改任何其他脚本、shader、`work/finish.py` 或二进制资产；测试临时目录均在系统临时目录并在验收后清理。
- **后续验收**：安装 Godot 4.7 官方导出模板后实际导出 macOS/Linux 包并启动验证；在 Blender 5.2 LTS 上用新字体回退跑一次生成器并与现有 `Pressure.blend`/`game/cabin.glb` 对比（需先获取资产锁）。

### 3. `feature/gameplay-b03`（已实现，待测试 Agent 验收）

- **实现**：按 `work/finish.py` 的 BALLAST LOG 叙事完成 B-03 压载紧急排压闭环：初始压差 `5.22 MPa`（上限 `4.20`）→ 读日志（`01:47 0522 !!`）→ 隔离 `V-03 OXYGEN` → 开 `V-04 BALLAST`（`4.62`）→ `V-05 PURGE`（`3.68` 安全）→ `SYS` 就绪 → 解锁 `B-03` 进入 `COMPLETE`；`R` 重置。可选 `INTERCOM`/`SONAR`/`B-02` 互动提供简报且不推进主线；乱序/误操作给规程提示且不损坏状态；重复操作返回当前状态说明。
- **模块**：新增 `game/scripts/mission_state.gd`（纯状态机，无 3D/UI 依赖）、`interactable.gd`（`Area3D`，`collision_layer=2`、`collision_mask=0`，不干扰第 1 层玩家移动）、`interaction_controller.gd`（9 个交互点集中注册、相机 2.8m 射线 `collision_mask=2`、仅命中/提示变化时通知 HUD、5 段内存生成 `AudioStreamWAV` 反馈音效）。`main.gd` 接入状态机/简报优先级/退出清理，`hud.gd` 新增准星高亮、交互提示、压差/目标状态条与非阻断简报卡，`project.godot` 增加 `interact`(E) 与 `reset_mission`(R)（既有 15 个动作不变，共 17 个），`main.tscn` 增加 `Interactions` 节点，`debug_tools.gd::verify()` 增加静默断言（17 动作、9 热区/层 2/可达性、完整主线与乱序拒绝、可选互动、`Esc` 优先关闭简报卡、运镜忽略 E/R、HUD 与交互音频在 CLI 禁用）。
- **硬约束保持**：未改 `*.gdshader`、`cabin_materials.gd`、`cabin_collisions.gd`、`cabin_lighting.gd`、`player_controller.gd`、`audio_controller.gd`、`camera_reel.gd`、`quality.gd`、`project.godot` 既有 15 动作、`main.tscn` 既有节点、`export_presets.cfg`、`work/*` 或任何二进制资产；默认 `ULTRA` 画面与 `tris`/压测基线保持。
- **静态可达性核对**：确认 9/9 交互点均嵌在 layer 1 碰撞盒内，交互射线保持仅 layer 2（`collision_mask=2`、`collide_with_bodies=false`）并由 `verify()` 断言；`valve_v05` 使用 `(1.45, 0.02, -3.30)` 安全站位（`(1.51, -3.35)` 与灭火器碰撞盒边界相接，不采用 `(1.51, -3.53)`）；`SYS` 箱体经 GUI 探针在 `(-0.85, 0.02, -3.45)` 站位确认清晰可见且提示自然。
- **实测**：`check`/`--verbose` 0 失败 0 泄漏；8 并发 `check` 两轮 16/16 通过；`shots` 7 图与默认 ULTRA 基线 fixed-fps A/B 噪声级一致（max 像素差 1）、无 HUD；`bench` `tris == 408062.0`；正常模式播完交互音效立即退出 3/3 0 泄漏；GUI 探针截图确认提示条、压差条、简报卡、安全色与完成态布局正常。
- **后续玩法扩展**：更多可交互设备与多任务状态机（可复用 `mission_state.gd` 模式）、音频分层环境音/交互音效/语音、HUD 任务面板与本地化字体；涉及 `mission_state.gd`/`interaction_controller.gd`/`hud.gd`/`main.gd` 的分支需避免并行修改同一状态机文件。

### 4. 方向 A（Diegetic Immersion，已实现 Slice 1–3）与方向 C 预留

- **范围与默认冻结**：Slice 1 统一 `Nautilus` audio bus / `M` 静音 / 4 个内存 WAV 层 / 雷达 `radar_phase`+`sonar_ping` 同步；Slice 2 全舱灯光与 `Glow*` 压差/警报/purge 编排（`L` 覆盖与 `shots/red.png` 基线严格不变）；Slice 3 `ocean.purge_turbulence`、`metal.deck_alarm`、`film.alarm_vignette` 三个默认 `0.0` 的严格等价 uniform（`0.0` 整段跳过、零新纹理采样）。CLI/`preview` 下 `diegetic` 冻结不写动态 uniform；`diegeticbench` 启用完整 Slice 1+2+3 逻辑但禁用 HUD 与新音频层，`PRESET`+`BENCH` 格式不变。
- **方向 C 接口（未来 Blender 拆件）**：`interaction_controller.interacted(spot_id, changed)` 信号、`interactable_visuals: Dictionary = {}` 空注册表；`diegetic_controller.mission_reset()` 信号及公开可读字段 `alarm_level`/`pressure_norm`/`vent_pulse`/`purge_pulse`/`purge_turbulence`/`deck_alarm`/`alarm_vignette`/`radar_phase`/`sonar_ping`。拆件网格约定 `Valve_V03_Wheel`/`Valve_V04_Wheel`/`Valve_V05_Wheel`/`Hatch_B03_Wheel`、`SysBulb_Green`/`SysBulb_Amber`/`SysBulb_Red`；既有 9 个交互点 ID/坐标/层 2 `Area3D`/射线层与 `Glow*`/`Radar`/`Ocean`/`Metal`/`GaugeGlass` 材质 tag 保持不变，避免返工。
- **验收边界**：`check`/并发/退出泄漏、CLI fixed-fps `shots` 7 图（含 `red.png`/`port.png`）零回归、`bench` vs `diegeticbench` `tris==408062.0` 与配对 Δavgms 红线，以及正常模式 GUI 探针（灯光/海面/甲板/暗角/信号/急退 0 泄漏）均需通过；详见 [ARCHITECTURE.md](ARCHITECTURE.md) Diegetic 章节。

### 5. 后续改进候选（未排期）

- 照明系统完善：`L` 键当前只切换部分灯组（见 [ARCHITECTURE.md](ARCHITECTURE.md) 已知限制），后续扩展为全灯组联动。
- HUD/本地化：内置 CJK 字体或中英文切换，避免依赖系统字体。
- 音频：分层环境音与交互反馈（已由方向 A 实现 `Nautilus` bus + 4 个内存音频层 + 统一静音；后续可扩展语音、更多环境层或 Blender 拆件音效挂点）。
- GUI 退出 `7 RIDs of type "Texture"` 告警：已由测试 Agent 只读二分定位为 Godot 4.7.2 引擎级 `ReflectionProbe` / `ReflectionAtlas` 退出清理缺失（RD 后端 `LightStorage::_reflection_atlas_clear()` 泄漏 6 个 cubemap `color_views` + 1 个 `color_buffer` = 7 个 Texture RID；Metal/Vulkan 复现、OpenGL3 Compatibility 不复现；仅退出 WARNING、退出码 0、不影响运行且不累计，详见 [ARCHITECTURE.md](ARCHITECTURE.md) 已知限制）。上游见 Godot issue [#122498](https://github.com/godotengine/godot/issues/122498) 与 PR [#124743](https://github.com/godotengine/godot/pull/124743)（目标 Godot 4.8）；项目侧不做 hack（不删 `ReflectionProbe`、不改 `UPDATE_ALWAYS`），待升级 Godot 4.8+ 自然消除。

## 多成员协作 / Worktree 分支规则

- **角色分工**：
  - 协调者（大脑）：拆分任务、拍板方案、安排合入顺序与验收；
  - 开发 Agent：在独立功能分支实现、自测，并按约定格式汇报；
  - 测试 Agent：维护基线与 A/B 回归、性能验收（含 `ABLATION.md`）。
- **工作树规则**：
  - 一条功能分支对应一个独立 worktree（命令见 [README.md](../README.md) 的「用 Git Worktree 协作」）；**严禁修改他人的 worktree、`main` 或正在验收的基线目录**。
  - 分支命名：`feature/<topic>`、`fix/<topic>`、`docs/<topic>`；基于 `origin/dev` 或明确标注的提交创建。
  - 测试 Agent 正在做 A/B 回归的工作树保持冻结（例如 `refactor-scenes` 验收期间不再改动）。
  - 一个分支只做一件事，不混入其他阶段的工作；单次提交围绕一个目的，说明原因。
  - 交付汇报包含：commit SHA、`git diff --stat`、验证命令与结果、需重点回归的风险点、遗留/阻塞项。
  - 权限：写权限未开通前只做本地提交、**不 push**；授权后推送功能分支并向 `dev` 发起合并请求，`main` 只由维护者从验收通过的 `dev` 更新。
- **提交前自测清单**：
  1. `godot --headless --path game --import` 无 error/warning；
  2. `godot --headless --verbose --path game -- check`：退出码 0、`checks failed 0`、无退出泄漏与 ERROR/WARNING（GUI 退出时已知的 Godot 4.7.2 ReflectionAtlas 7 Texture RID 引擎告警除外，见 [ARCHITECTURE.md](ARCHITECTURE.md)）；
  3. GUI `godot --path game -- shots`（设置 `NAUT_SHOTS`）：7 张 PNG 正常、无 shader 编译报错，并覆盖 `NAUT_SHOTS` 未设置/普通文件（exit 1、无 `(error 0)`、原文件不变）/嵌套目录自动创建（exit 0）三种边界；视觉改动需用 `--fixed-fps 60` 对基线做逐像素 A/B 或截图目检；
  4. 性能改动运行 `bench`、`highbench` 与 `lowbench`，同机同轮对比并记录 FPS/p95/tris；
  5. 文档改动检查相对链接与文件引用全部存在，不写入本机私有绝对路径或临时脚本路径。

## 文件锁定与资产约定

- **二进制资产禁止并行修改**：[Pressure.blend](../Pressure.blend)、[game/cabin.glb](../game/cabin.glb) 与金属贴图（`game/metal_plate*.jpg`，连同前两者合计约 41 MB）不便合并。需要修改时先在协作通道/Issue 声明并预约时间窗，拿到独占锁后由单一 owner 编辑、导出、提交；锁释放前其他成员不得运行 `work/build.py`/`work/finish.py` 或重新导出 `cabin.glb`。
- **改几何后的联动**：同步导出 `game/cabin.glb`；若舷窗或雷达位置变化，同步更新 `game/scripts/cabin_materials.gd` 顶部常量与对应 shader 的 uniform 默认值（镜像规则见 [ARCHITECTURE.md](ARCHITECTURE.md)）。
- **生成器**：[work/build.py](../work/build.py) 与 [work/finish.py](../work/finish.py) 会覆盖 `Pressure.blend` 与 `game/cabin.glb`，运行前先提交手工修改并确认已拿到资产锁。`build.py` 已具备跨平台字体回退（环境变量/候选路径/Blender 默认字体），但实际重跑仍需 Blender 5.2 LTS，并建议先对比生成结果再覆盖二进制资产。
- **Git LFS 评估**：当前**未启用** Git LFS（[.gitattributes](../.gitattributes) 仅声明 `binary`，本机也未安装 `git lfs`）。现有二进制约：`Pressure.blend` 6.9 MB、`game/cabin.glb` 19 MB、6 张贴图约 15 MB。若后续模型/贴图进入高频迭代，再统一评估迁移 LFS（新增 filter 规则、迁移历史或在新克隆启用）；迁移前需通知所有协作者安装 LFS 并重新克隆。在此之前以独占锁 + 小步提交控制冲突。
- **高冲突代码文件**：`game/scripts/main.gd`、`quality.gd`、`mission_state.gd`、`interactable.gd`、`interaction_controller.gd`、`cabin_materials.gd`、`cabin_lighting.gd`、`player_controller.gd`、`hud.gd`、`audio_controller.gd`、`debug_tools.gd`、`game/project.godot`、`game/main.tscn`。同一时间尽量只由一条分支修改；确需多分支改动时先合并前序分支、rebase 后再提交，并在汇报中列明涉及文件。
- **协作 Issue 跟进**：[Issue #1 协作权限申请：@Komorebi-GZM](https://github.com/liang-zhi-yi/Nautilus/issues/1) 当前为 **OPEN**（未指派）。维护者授权前保持本地提交；授权后在 Issue 回复确认，并按 [README.md](../README.md) 的 push + 向 `dev` 发起合并请求流程推进。权限或仓库其他问题统一用 Issue 跟踪，避免只在聊天中口头约定。

## 验收与发布节奏

1. 开发 Agent 在功能分支完成实现与自测，向协调者提交汇报；
2. 测试 Agent 做基线/A-B/回归与性能验收，结论写入测试报告（含 `ABLATION.md`）；
3. 协调者依据报告决定是否合入 `dev`（有冲突先 rebase/解决），`main` 只保留验收稳定版本；
4. 每个里程碑合并后更新本文件的分支状态表与相关链接，保持文档与代码同步。
