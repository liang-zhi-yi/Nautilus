# 路线图与协作规范

本文记录当前分支进展、后续阶段规划与多人协作约定。运行时结构、输入/Shader 约定见 [ARCHITECTURE.md](ARCHITECTURE.md)。

## 当前分支栈与状态

以下为基于 `origin/dev` 的本地提交栈（**尚未合并或推送**；`main` 保留稳定版本）：

| 分支 / 引用 | 提交 | 状态与内容 |
|---|---|---|
| `main` / `origin/dev` | `4792364` | 基线版本：B-03 场景、Godot 工程与 Blender 源文件。基线性能（Apple M2 / Metal 4.0 / Forward+ / 1600×900）：`bench` 23.85 FPS、`lowbench` 37.09 FPS、`tris` 408,062。 |
| `feature/refactor-scenes` | `331130e` | `walk.gd` 拆分为 `game/scripts/` 模块、退出泄漏初版修复、`NAUT_SHOTS` 校验；待测试 Agent A/B 验收。注意：其 0.25 秒固定音频排空在并发或高负载下会偶发泄漏，已由 `feature/input-hud` 的“等待 2 次 AudioServer mix 周期”方案修复，合并时勿回退。 |
| `feature/input-hud` | `c6414f2` | 15 个 `InputMap` 动作、运镜防误触、两段式 `Esc`、HUD（所有 preview/CLI 模式隐藏）、2 次 `AudioServer` mix 周期音频排空加固；单进程与 8 并发 `check` 均 0 泄漏。 |
| `feature/shaders-polish` | `41fce51` | 清理死变量（`damp`/`fresnel`/`p`）、舷窗/雷达/甲板坐标 uniform 参数化、移除 `Radar` 上无效的 `grime` 绑定；`--fixed-fps 60` 截图 A/B 逐像素验证零视觉变化。 |
| `feature/docs-roadmap` | `1abb2ac` | 更新 [README.md](../README.md)，新增本文档与 [ARCHITECTURE.md](ARCHITECTURE.md)。 |
| `feature/perf-tuning` | 本分支（基于 `1abb2ac`） | 三档画质预设（默认 `ULTRA` 保持原视觉基线；`HIGH` 关 SSR + 全灯阴影；`LOW` 再关体积雾/TAA、目标宽度 960、关 DOF）、`P` 循环切换与 toast、`highbench` CLI、`verify()` 阴影恢复/切档断言；待测试 Agent 验收。 |

提交链：`4792364 → 331130e → c6414f2 → 41fce51 → 1abb2ac → feature/perf-tuning`。`ABLATION.md` 已完成；在测试 Agent 完成 `refactor-scenes` A/B 回归与各功能分支验收后，由协调者决定合入 `dev` 的顺序；每个功能分支从已验收的最新提交拉出，避免跨分支重复实现。

## 后续阶段与模块归属

明确文件归属，避免多条分支在同一批文件上冲突。

### 1. `feature/perf-tuning`（已实现，待测试 Agent 验收）

- **依据**：测试 Agent 的 `ABLATION.md`（安静门控 control = 46.11 FPS / 21.69 ms）：`scale 0.8`、`31→3` 灯、关阴影、关 SSR、TAA、ReflectionProbe 为有效收益项；`metal_std`（视觉降级大）、关 `film`（观感损失大）与 `ocean`/`radar`/`glass` 替换、`cullback` 不采用或收益过低。
- **实现**：`game/scripts/quality.gd` 集中定义三档预设（`ULTRA` 默认 / `HIGH` / `LOW`），`cabin_lighting.gd` 的 `apply_quality()` 管理 SSR/体积雾与原始阴影灯集合恢复，`player_controller.gd` 管理 TAA/目标宽度/DOF，`main.gd` 用 `P` 三档循环并提供 `bench`（ULTRA）/`highbench`（HIGH）/`lowbench`（LOW），`debug_tools.gd` 增加 `PRESET` 输出与切档/阴影恢复断言。精确配置表与阴影防误开逻辑见 [ARCHITECTURE.md](ARCHITECTURE.md)。
- **实测（Apple M2 / Metal 4.0 / Forward+ / 1600×900，`--disable-vsync` 本地单轮）**：`ULTRA` 46.2 FPS / p95 23.6 ms；`HIGH` 61.0 FPS / p95 18.0 ms；`LOW` 109.4 FPS / p95 18.8 ms；三档 `tris` 均为 408,062.0，`avgFPS` 单调提升，超过原定目标（normal ≥ 30、low ≥ 55–60 FPS）。最终数据以测试 Agent 同机同轮验收为准。
- **涉及文件**：`game/scripts/quality.gd`（新增）、`main.gd`、`cabin_lighting.gd`、`player_controller.gd`、`debug_tools.gd`、`README.md`、`docs/ARCHITECTURE.md`、`docs/ROADMAP.md`；未改 `*.gdshader`、`project.godot`、`InputMap` 或资产。
- **约束**：不删除/减少任何灯光，不改 `*.gdshader`、`cull_mode`，不关 Film；默认 `ULTRA` 保持基线视觉；与核心玩法分支避免并行修改 `main.gd`/`project.godot` 等共享文件；后续优化须同机同轮记录 `bench`/`highbench`/`lowbench`/`tris`。

### 2. `feature/export-crossplatform`

- **目标**：补齐 macOS/Linux 导出预设与验证（[game/export_presets.cfg](../game/export_presets.cfg) 当前仅 Windows 预设且引用未入库的 `work/template.exe`）；提供模板获取/配置说明；补齐文档。
- **Blender 生成器跨平台**：[work/build.py](../work/build.py) 第 69–70 行硬编码 Windows 字体路径（Impact / Consolas Bold），需改为跨平台字体查找/回退（系统字体或随仓库字体），并同步检查 [work/finish.py](../work/finish.py) 的跨平台行为；改动前后需对比导出模型，保持外观与几何一致。
- **预计涉及文件**：`game/export_presets.cfg`、`work/build.py`、`work/finish.py`、`work/` 下的字体/模板说明、`docs/` 文档。**生成器运行前必须先拿到资产锁并提交手工修改。**

### 3. 核心玩法阶段

- **目标**：交互系统（舱门、阀门、控制台、日志等可交互对象与提示）、任务循环、音频分层（环境音/交互音效/语音）。
- **预计涉及**：新增 gameplay 脚本目录（例如 `game/scripts/gameplay/`）以及 `game/scripts/main.gd`、`player_controller.gd`、`hud.gd`、`audio_controller.gd`、`game/project.godot`（新增 `InputMap` 动作）、`game/main.tscn`。
- **约定**：动手前先补接口/状态机文档或 ADR；`InputMap` 只增不改既有动作语义；保持所有 CLI/preview 模式下 HUD 隐藏与输入禁用；不改变现有 `check` 输出格式。

### 4. 后续改进候选（未排期）

- 照明系统完善：`L` 键当前只切换部分灯组（见 [ARCHITECTURE.md](ARCHITECTURE.md) 已知限制），后续扩展为全灯组联动。
- HUD/本地化：内置 CJK 字体或中英文切换，避免依赖系统字体。
- 音频：分层环境音与交互反馈。
- 跟踪并处理 GUI 退出时的 `7 RIDs of type "Texture"` 引擎级告警（Godot 上游修复或渲染清理方案研究）。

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
  2. `godot --headless --verbose --path game -- check`：退出码 0、`checks failed 0`、无退出泄漏与 ERROR/WARNING（GUI 已知的 7 RIDs Texture 除外）；
  3. GUI `godot --path game -- shots`（设置 `NAUT_SHOTS`）：7 张 PNG 正常、无 shader 编译报错；视觉改动需用 `--fixed-fps 60` 对基线做逐像素 A/B 或截图目检；
  4. 性能改动运行 `bench`、`highbench` 与 `lowbench`，同机同轮对比并记录 FPS/p95/tris；
  5. 文档改动检查相对链接与文件引用全部存在，不写入本机私有绝对路径或临时脚本路径。

## 文件锁定与资产约定

- **二进制资产禁止并行修改**：[Pressure.blend](../Pressure.blend)、[game/cabin.glb](../game/cabin.glb) 与金属贴图（`game/metal_plate*.jpg`，连同前两者合计约 41 MB）不便合并。需要修改时先在协作通道/Issue 声明并预约时间窗，拿到独占锁后由单一 owner 编辑、导出、提交；锁释放前其他成员不得运行 `work/build.py`/`work/finish.py` 或重新导出 `cabin.glb`。
- **改几何后的联动**：同步导出 `game/cabin.glb`；若舷窗或雷达位置变化，同步更新 `game/scripts/cabin_materials.gd` 顶部常量与对应 shader 的 uniform 默认值（镜像规则见 [ARCHITECTURE.md](ARCHITECTURE.md)）。
- **生成器**：[work/build.py](../work/build.py) 与 [work/finish.py](../work/finish.py) 会覆盖 `Pressure.blend` 与 `game/cabin.glb`，运行前先提交手工修改并确认已拿到资产锁。跨平台字体方案落地前（见 `feature/export-crossplatform`），macOS/Linux 不要直接重跑生成器。
- **Git LFS 评估**：当前**未启用** Git LFS（[.gitattributes](../.gitattributes) 仅声明 `binary`，本机也未安装 `git lfs`）。现有二进制约：`Pressure.blend` 6.9 MB、`game/cabin.glb` 19 MB、6 张贴图约 15 MB。若后续模型/贴图进入高频迭代，再统一评估迁移 LFS（新增 filter 规则、迁移历史或在新克隆启用）；迁移前需通知所有协作者安装 LFS 并重新克隆。在此之前以独占锁 + 小步提交控制冲突。
- **高冲突代码文件**：`game/scripts/main.gd`、`quality.gd`、`cabin_materials.gd`、`cabin_lighting.gd`、`player_controller.gd`、`hud.gd`、`audio_controller.gd`、`debug_tools.gd`、`game/project.godot`、`game/main.tscn`。同一时间尽量只由一条分支修改；确需多分支改动时先合并前序分支、rebase 后再提交，并在汇报中列明涉及文件。
- **协作 Issue 跟进**：[Issue #1 协作权限申请：@Komorebi-GZM](https://github.com/liang-zhi-yi/Nautilus/issues/1) 当前为 **OPEN**（未指派）。维护者授权前保持本地提交；授权后在 Issue 回复确认，并按 [README.md](../README.md) 的 push + 向 `dev` 发起合并请求流程推进。权限或仓库其他问题统一用 Issue 跟踪，避免只在聊天中口头约定。

## 验收与发布节奏

1. 开发 Agent 在功能分支完成实现与自测，向协调者提交汇报；
2. 测试 Agent 做基线/A-B/回归与性能验收，结论写入测试报告（含 `ABLATION.md`）；
3. 协调者依据报告决定是否合入 `dev`（有冲突先 rebase/解决），`main` 只保留验收稳定版本；
4. 每个里程碑合并后更新本文件的分支状态表与相关链接，保持文档与代码同步。
