# 架构说明

本文描述当前运行时结构（对应 `feature/shaders-polish` / `41fce51` 之后的代码状态）。所有路径均相对于仓库根目录。

## 场景与节点树

入口场景 [game/main.tscn](../game/main.tscn) 只保留节点结构与脚本引用；实际场景内容（`cabin.glb` 实例、灯光、反射探针、碰撞体、玩家、相机、手电、HUD 控件）由各模块在初始化时创建并挂到根节点 `Ballast` 下：

```text
Ballast (Node3D, game/scripts/main.gd)
├── Materials (Node, game/scripts/cabin_materials.gd)
├── Lighting (Node, game/scripts/cabin_lighting.gd)
├── Collisions (Node, game/scripts/cabin_collisions.gd)
├── Player (Node, game/scripts/player_controller.gd)
├── Reel (Node, game/scripts/camera_reel.gd)
├── Audio (AudioStreamPlayer, game/scripts/audio_controller.gd)
├── Debug (Node, game/scripts/debug_tools.gd)
├── Interactions (Node3D, game/scripts/interaction_controller.gd)
└── HUD (CanvasLayer, layer=10, visible=false, game/scripts/hud.gd)
```

除 `Audio`（自身即播放器）、`Interactions`（`Node3D`，承载 9 个无可见网格的 `Area3D` 交互热区子节点）与 `HUD`（自身即 `CanvasLayer`）外，其余节点是纯控制器；它们在 `setup(host)` 中把模型、灯光、碰撞体、`CharacterBody3D` 玩家、`Camera3D` 等 3D 节点直接 `add_child` 到 `Ballast`，以保持与原单脚本版本一致的可视节点顺序和渲染结果。控制器节点本身不承载 3D 变换。

## 模块职责

| 文件 | 职责 |
|---|---|
| [main.gd](../game/scripts/main.gd) | 入口与编排：持有各模块引用，决定初始化顺序与 CLI 模式分发；维护 `preview`/`record`/`cli_mode`、`mission`、`briefing_open` 状态；负责 `InputMap` 输入分发、两段式 `Esc`（简报卡优先）、`E` 交互与 `R` 重置、全屏切换、鼠标捕获切换、统一退出 `quit_game()`（先 `interactions.shutdown()` 再 `audio.shutdown()`）与窗口关闭接管。 |
| [quality.gd](../game/scripts/quality.gd) | 三档画质预设集中配置：`QUALITY_ULTRA`/`QUALITY_HIGH`/`QUALITY_LOW` 枚举、循环顺序 `ORDER`、预设名 `NAME`、HUD 文案 `LABEL` 与 `CONFIG`（SSR/体积雾/TAA/灯阴影/3D 目标宽度/DOF）。 |
| [diegetic_controller.gd](../game/scripts/diegetic_controller.gd) | 方向 A 声光编排逻辑：压力归一化平滑、`alarm_level` 上升 2.5/s、下降 0.6/s（`<0.001` 且目标为 0 时 snap 到 0）、`purge_pulse`（V-05 触发后按 `dt/2.0` 衰减）、`vent_pulse`（V-04 置 `0.45`、按 `dt/1.2` 衰减）、`purge_turbulence=max(purge_pulse,vent_pulse)`、`deck_alarm=alarm_level`、`alarm_vignette=alarm_level`（阈值 `>0.002` 或精确归零才写 shader，CLI 仅初始化写回 `0.0`）、CPU `radar_phase` 回绕 ping、`sonar_ping` 衰减、`ping_count`；驱动灯光/音频/雷达与 `ocean`/`deck_metal`/`film` uniforms；方向 C 预留 `signal mission_reset()` 与公开只读状态字段（`alarm_level`/`pressure_norm`/`vent_pulse`/`purge_pulse`/`purge_turbulence`/`deck_alarm`/`alarm_vignette`/`radar_phase`/`sonar_ping`）。 |
| [mission_state.gd](../game/scripts/mission_state.gd) | B-03 压载紧急排压纯状态机（`RefCounted`，不依赖 3D/UI）：初始压差 5.22 MPa、安全上限 4.20 MPa、7 个阶段、各阀/日志/SYS/舱门标志；`interact(id)` 返回 `{ok,message,sfx,briefing_title,briefing_body,changed}`，`reset()` 重置全部状态与压差；含可选互动与误操作规程提示。 |
| [interactable.gd](../game/scripts/interactable.gd) | 可复用 `Area3D` 交互热区：`collision_layer=2`（bit 2，独立交互层）、`collision_mask=0`，`monitoring=false`、`monitorable=true`，带 `SphereShape3D` 半径与 `interact_id`/`display_name`；不参与第 1 层玩家移动/碰撞。 |
| [interaction_controller.gd](../game/scripts/interaction_controller.gd) | 集中注册 9 个交互点（`SPOTS`/`interactables`）；从 `player.cam` 向 -Z 发最大 2.8m 射线（`collision_mask=2`、`collide_with_areas=true`、`collide_with_bodies=false`），仅在命中 ID 或 prompt 变化时通知 HUD；提供 `interact_focused()`/`refresh_prompt()`/`clear_focus()`；正常游玩时用内存生成的程序化 `AudioStreamWAV` 反馈音效，`shutdown()` 停播清流并清空缓存；方向 C 预留 `signal interacted(spot_id, changed)`（每次 `interact_focused()` 取得 mission 结果后发出）与空注册表 `interactable_visuals: Dictionary`。 |
| [cabin_materials.gd](../game/scripts/cabin_materials.gd) | 实例化 `cabin.glb` 并挂到根节点；遍历 `MeshInstance3D` 各表面，按材质名分组覆写（`Glow*` 查表与自发光、`GaugeGlass`、`Radar`、`Ocean`、metal），绑定 Shader uniform；返回 `GlowCool` 材质供照明切换使用；暴露 `radar_material`、`glow_materials`、`ocean_material`、`metal_materials` 与仅含 `Diamond`/`Stripe` 的 `deck_metal_materials`（新 shader uniform 默认显式绑定 `0.0`）供 diegetic 编排使用；顶部集中声明模型锚点常量。 |
| [cabin_lighting.gd](../game/scripts/cabin_lighting.gd) | 创建 `Environment`、`CameraAttributesPractical`（lens）、全部 `OmniLight3D`/`SpotLight3D`、全屏 Film `ColorRect`（暴露 `film_material`，`alarm_vignette` 默认 `0.0`）、`ReflectionProbe`；提供 `switch_power()`（`L` 键，基础状态与最终写入分离，覆盖面/能量/可见性保持原语义）、`sweep_step(dt)`、`register_light()`/`apply_quality()`（按预设切换 SSR/体积雾与阴影，仅恢复原始阴影灯集合），以及 `set_glow_materials()`/`set_diegetic_active()`/`update_diegetic()`/`reset_diegetic()`（压差编排；不写 `visible`/`shadow_enabled`/SSR/VF/ambient）。 |
| [cabin_collisions.gd](../game/scripts/cabin_collisions.gd) | 创建舱体、地板/天花板、侧壁与工作台/控制台的静态 `StaticBody3D` + `BoxShape3D` 碰撞盒（`block()`）。 |
| [player_controller.gd](../game/scripts/player_controller.gd) | 创建 `CharacterBody3D` 胶囊玩家、`Camera3D`、手电 `SpotLight3D`；处理鼠标视角、WASD/Shift 移动（`InputMap` 动作）、右键近看（DOF 与 FOV）；`apply_quality()` 切换 TAA、3D 目标宽度与 DOF，`apply_resolution()` 按当前预设计算缩放；`low` 为 `preset == QUALITY_LOW` 的只读属性。 |
| [camera_reel.gd](../game/scripts/camera_reel.gd) | 20 秒运镜：`start()`/`end()`/`step(dt)`/`compose()`/`dolly()`；保存并恢复相机、FOV、手电、照明状态与 lens DOF；`record`（`reel` 参数）模式下结束时调用 `main.quit_game()`。 |
| [audio_controller.gd](../game/scripts/audio_controller.gd) | 继承 `AudioStreamPlayer`；运行时幂等创建 `Nautilus` bus（send `Master`），hull/交互 SFX/4 个 diegetic 层均路由至该 bus；`M` 同步切 `AudioServer.set_bus_mute` 与 `stream_paused`（`muted`）；仅 `enable_layers=true` 时在内存生成 16kHz/16-bit/mono 4 层（stress 3.2s 循环 102,400B、vent 1.2s 38,400B、purge 2.0s 64,000B、ping 0.7s 22,400B，合计 227,200B）；`set_pressure_stress()` 映射 −34→−14 dB / pitch .92→1.06；`shutdown()` 停止全部播放器、清 stream/缓存、复位 bus mute 后等待 2 次音频 mix 周期。 |
| [debug_tools.gd](../game/scripts/debug_tools.gd) | CLI 自测与调试：`verify()`、`shots()`、`benchmark()`，以及 `dispatch()`/`press_key()` 输入模拟辅助；`verify()` 全程只输出 4 行 `check ...` 与 `checks failed <n>`，其余断言（含三档画质与阴影恢复、17 个 InputMap 动作、9 个交互点/可达性、完整排压状态机、可选互动、Esc/E 简报优先级、运镜忽略 E/R、HUD/交互音频在 CLI 禁用）静默计数；`benchmark()` 在原有 `BENCH ...` 行前输出 `PRESET <NAME>` 行；`shots()` 按序校验 `NAUT_SHOTS`（空值 / 普通文件 / 目录创建失败均打印清晰错误并 `quit_game(1)`，普通文件在创建目录前拦截，不输出误导性的 `(error 0)`，已存在目录直接复用，不存在则递归创建）。 |
| [hud.gd](../game/scripts/hud.gd) | `CanvasLayer` HUD：中心准星（指向交互点时放大高亮）、准星下交互提示、右上角压差/当前目标状态条、右侧非阻断简报卡、左下操作提示条、顶部短时 toast；仅正常游玩启用，所有 CLI/preview 模式禁用；系统字体回退。 |

## 启动初始化顺序与每帧流程

`main.gd::_ready()` 的顺序与原始单脚本实现保持一致：

1. `get_tree().auto_accept_quit = false`，由 `main` 接管窗口关闭请求。
2. `materials.apply(self)`：加载 `cabin.glb` 并完成材质覆写，返回 `GlowCool` 材质作为 `cold`。
3. `lighting.setup(self, cold)`：Environment、lens、灯光、Film 层与 ReflectionProbe。
4. `collisions.setup(self)`：静态碰撞盒。
5. `player.setup(self, lighting.env, lighting.lens)`：玩家胶囊、相机、手电、分辨率监听。
6. `lighting.register_light(player.lamp)` 将手电登记进灯光管理（原始阴影灯集合），随后 `apply_quality(QUALITY_ULTRA)` 应用默认画质（与基线状态完全一致）。
7. `reel.setup(self, player.cam, lighting.lens, lighting, player, record)`：运镜引用与 `record` 标记。
8. `audio.setup(not cli_mode)`：创建/复用 `Nautilus` bus，加载 `hull.ogg`、循环播放、0.9 秒淡入到 -2.5 dB；仅非 CLI 模式生成 4 个内存音频层（CLI 不创建新播放器/WAV）。
9. `debug_tools.setup(self, lighting, player, audio, reel, interactions)`。
10. `mission = MissionState.new()`，随后 `interactions.setup(self, self, player, mission, not cli_mode)`：注册 9 个 `Area3D` 交互热区；仅非 CLI 模式创建交互音效播放器与 5 段内存 WAV。
11. `lighting.set_glow_materials(materials.glow_materials)`、`lighting.set_diegetic_active(not cli_mode or diegeticbench)`，随后 `diegetic.setup(self, mission, lighting, materials, audio, active)`：初始化压力平滑/警报/脉冲/雷达相位并绑定灯光与音频。`cli_mode`（check/shots/bench/highbench/lowbench/reel）下灯光 `_diegetic_active=false`，能量与基线逐值一致。
12. `hud.setup(self, not cli_mode)`：`cli_mode` 为真时不构建 UI、不可见且关闭处理；随后 `_refresh_mission_hud()` 写入初始压差与目标（CLI 下 HUD 方法为空操作）。
13. 模式分发（优先级从高到低）：`reel` → `check` → `bench`/`highbench`/`lowbench`/`diegeticbench`（分别应用 ULTRA/HIGH/LOW/ULTRA 预设；`diegeticbench` 启用 diegetic 逻辑但仍禁用 HUD 与新音频层）→ `shots` → 正常游玩（设置鼠标捕获、`hud.sync_state()` 并刷新任务 HUD）。

每帧：

- `_process(dt)`：`lighting.sweep_step(dt)`，随后 `reel.step(dt)`；`Diegetic` 节点独立 `_process(dt)` 在 active 时驱动压力平滑、警报/脉冲、灯光编排、雷达相位/ping 与音频更新。
- `_physics_process(dt)`：`preview` 或 `reel.touring` 为真时直接返回，否则 `player.physics_step(dt)`。

状态变量：

- `cli_mode`：用户参数包含 `shots`/`check`/`bench`/`highbench`/`lowbench`/`reel`/`diegeticbench` 任一 → 禁用 HUD，进入预览/工具流程；`diegeticbench` 例外地激活 diegetic 逻辑（灯光/雷达）但保持 HUD 与新音频层禁用。
- `preview`：初始等于参数含 `shots`；各 CLI 模式分支中置为 `true`，用于在输入与物理层屏蔽玩家操作。
- `record`：参数含 `reel`。

## 统一退出与音频排空约定

- 所有退出路径都走 `main.quit_game(code := 0)`：
  - `Esc` 第二次按下（鼠标未捕获且非运镜）；
  - 窗口关闭（`NOTIFICATION_WM_CLOSE_REQUEST`）；
  - `check`/`shots`/`bench`/`highbench`/`lowbench` 完成（`check` 退出码为失败断言数，`shots` 失败也汇总非零）；
  - `reel` 运镜录制结束。
  - `_quitting` 标志防止重入。
- `quit_game()` 先调用 `interactions.shutdown()`（停止交互音效播放器、`stream = null`、清空内存 WAV 缓存），再 `await audio.shutdown()`，最后 `get_tree().quit(code)`；交互音效与 `hull.ogg` 共享后续 2 次 `AudioServer` mix 周期的排空窗口，正常模式播完音效立即退出亦为 0 音频/ObjectDB 泄漏。
- `audio.shutdown()`：`stop()`、`stream = null`，然后等待 **2 次 `AudioServer` mix 周期**（通过 `AudioServer.get_time_since_last_mix()` 回落判定发生了新的 mix；`SHUTDOWN_TIMEOUT_MS = 1000` 兜底）后才返回。
- 原因：`hull.ogg` 的 Ogg 播放实例（`OggPacketSequence`、`AudioStreamOggVorbis`、`AudioStreamPlaybackOggVorbis`、`OggPacketSequencePlayback`）及 `res://hull.ogg`、`res://hull.ogg::OggPacketSequence_*` 由音频线程持有；不等音频线程处理停播就退出会打印 `ObjectDB instances were leaked at exit` / `resources still in use at exit`。固定 0.25 秒等待在 CPU 竞争下会偶发失败，因此**不要改回固定延时**。
- 实测现状：headless 单进程与 8 并发 `check` 均 0 泄漏；GUI 退出仅剩「已知限制」记录的 Godot 4.7.2 引擎级 ReflectionAtlas 纹理 RID 告警（固定 7 个 Texture RID，非项目代码泄漏）。

## InputMap 动作表

定义在 [game/project.godot](../game/project.godot) 的 `[input]` 段（共 17 个动作），全部 `deadzone = 0.2`。移动动作按 `physical_keycode` 绑定（不受键盘布局影响），其余键盘动作按 `keycode` 绑定：

| 动作 | 绑定 | 用途 |
|---|---|---|
| `move_forward` | `W`（physical） | 向前移动 |
| `move_back` | `S`（physical） | 向后移动 |
| `move_left` | `A`（physical） | 向左移动 |
| `move_right` | `D`（physical） | 向右移动 |
| `sprint` | `Shift` | 快走（1.64 → 2.77） |
| `zoom` | 鼠标右键 | 近看（FOV 61 → 40 + DOF） |
| `toggle_flashlight` | `F` | 开关手电 |
| `toggle_lights` | `L` | 主照明 / 应急照明切换 |
| `toggle_mute` | `M` | 静音开关 |
| `toggle_perf` | `P` | 循环切换三档画质（ULTRA → HIGH → LOW） |
| `toggle_tour` | `C` | 开始 / 退出运镜 |
| `toggle_fullscreen` | `F11` | 窗口 / 全屏切换 |
| `release_mouse` | `Tab` | 释放鼠标 |
| `back_or_quit` | `Esc` | 返回或退出（两段式） |
| `exit_tour` | `Space` | 运镜中退出运镜 |
| `interact` | `E` | 与准星指向的交互点互动 / 关闭简报卡 |
| `reset_mission` | `R` | 完成排压后重置演练状态与压差 |

`player_controller.gd` 使用 `Input.get_action_strength()`（WASD）与 `Input.is_action_pressed()`（`sprint`/`zoom`）；`main.gd` 使用 `event.is_action_pressed()` 分发按键。除 [debug_tools.gd](../game/scripts/debug_tools.gd) 构造模拟输入事件外，脚本中不再硬编码 keycode。

## 输入状态机

- `preview == true` 时 `handle_input()` 直接返回，CLI 模式不响应任何输入；此时 HUD 也处于禁用状态。
- 键盘事件（`pressed && !echo`）按固定顺序判定：
  1. `toggle_mute`（M）：切换 `audio.stream_paused` 并 toast。**任何状态**都可触发（包括运镜中）。
  2. `toggle_fullscreen`（F11）：切换窗口/全屏并延迟调用 `apply_resolution()`。**任何状态**都可触发，不打断运镜。
  3. `reel.touring == true`（运镜中）：仅 `toggle_tour`（C）、`back_or_quit`（Esc）、`exit_tour`（Space）调用 `reel.end()` 并 toast「退出运镜」；其余按键（WASD、Shift、L、F、P、Tab、E、R 等）直接忽略，既不退出运镜也不触发自身功能。
  4. 非运镜且简报卡打开：`interact`（E）或 `back_or_quit`（Esc）只调用 `close_briefing()` 并立即返回，不会触发交互、释放鼠标或退出。
  5. 非运镜：`toggle_tour`（C）→ 关闭可能打开的简报卡后 `reel.start()` + toast「开始运镜」；`interact`（E）→ `interact_focused()`（要求 `can_interact()`：非 preview、非运镜、鼠标捕获、无简报卡）；`reset_mission`（R）→ `reset_mission()`（仅 `COMPLETE` 状态执行重置，否则拒绝并提示）；`toggle_perf`（P）→ `cycle_quality()`（ULTRA → HIGH → LOW → ULTRA）并 toast 当前档位；`back_or_quit`（Esc）→ `handle_back()`；`toggle_flashlight`（F）；`toggle_lights`（L）；`release_mouse`（Tab）→ `Input.mouse_mode = MOUSE_MODE_VISIBLE`。
- 运镜状态 `reel.touring` 由 [camera_reel.gd](../game/scripts/camera_reel.gd) 维护：`dolly(t)` 持续 20 秒后自动 `end()`；`end()` 恢复 `saved_cam`、`cam.fov = 61`、手电可见性、照明电源与 lens DOF 参数。
- `Esc` 两段式（`handle_back()`）：
  - 简报卡打开时：先由上方简报分支 `close_briefing()` 关闭卡片并返回（不释放鼠标、不退出）；
  - 运镜中：先由运镜分支 `reel.end()` 退出运镜，不退出程序；
  - 非运镜且 `Input.mouse_mode == MOUSE_MODE_CAPTURED`：切换为 `MOUSE_MODE_VISIBLE`，HUD 提示条切到释放态并弹出 toast「按 Esc 再次退出 / 点击继续漫游」；
  - 非运镜且鼠标未捕获：`quit_game()` 干净退出。
- 鼠标与视角（非运镜）：任意鼠标键按下 → `MOUSE_MODE_CAPTURED`；仅捕获态下 `InputEventMouseMotion` 驱动 `player.look()`。`Tab` 只负责释放，不切换回捕获；点击鼠标恢复捕获。
- 画质切换（`P`）只在非运镜状态生效；运镜中 `P` 与其他非退出键一样被忽略。默认启动与 `bench` 使用 `ULTRA`，`highbench` 使用 `HIGH`，`lowbench` 使用 `LOW`（详见下节）。

## B-03 紧急排压玩法与交互系统（feature/gameplay-b03）

### 状态机（mission_state.gd）

- 初始压差 `5.22 MPa`，安全上限 `4.20 MPa`；`V-04 BALLAST` 泄压后 `4.62 MPa`，`V-05 PURGE` 吹除后 `3.68 MPa`（进入安全区）。
- 主线阶段：`INSPECT_LOG` → `ISOLATE_OXYGEN` → `VENT_BALLAST` → `PURGE_TANKS` → `RESET_SYS` → `UNLOCK_HATCH` → `COMPLETE`；对应目标文本由 `get_objective_text()` 提供，HUD 右上角实时显示。
- 每个 `interact(id)` 返回统一结果字典：`ok`、`message`（toast）、`sfx`（`click`/`deny`/`vent`/`purge`/`confirm`）、`briefing_title`/`briefing_body`、`changed`。
- 乱序/误操作只返回规程提示（`ok=false`）且不改变状态或压差：如未读日志先动阀门、未隔离 `V-03` 先开 `V-04`、未完成 `V-05` 或 `SYS` 未就绪就尝试解锁 `B-03`。已完成的阀门/日志再交互返回当前状态说明；可选互动（`intercom`、`sonar_console`、`hatch_b02`）只返回简报/状态卡，不推进主线。
- `COMPLETE` 后 `R` 调用 `main.reset_mission()` → `mission.reset()` 恢复全部标志与 `5.22 MPa`；未完成时按 `R` 仅提示「完成紧急排压并解锁 B-03 后可按 R 重置演练」且状态不变。

### 交互点（9 个，集中注册于 interaction_controller.gd）

交互射线从 `player.cam.global_position` 沿相机 -Z 方向发射，最大距离 `REACH = 2.8m`，`PhysicsRayQueryParameters3D` 设置 `collision_mask=2`、`collide_with_areas=true`、`collide_with_bodies=false`；每个 `Area3D`（[interactable.gd](../game/scripts/interactable.gd)）为 `collision_layer=2`、`collision_mask=0`，不进入玩家第 1 层移动碰撞，也不会被 `cabin_collisions.gd` 的墙体碰撞盒挡住射线。热区均使用题目给定坐标，无需向舱内偏移；半径按可接近距离收敛（阀 `.28`、舱门 `.34`、面板 `.36–.38`），避免玩家极近贴墙时相机落入球体内部导致 `hit_from_inside=false` 漏检。

静态可达性预检（测试 Agent）：9/9 交互点坐标均嵌在第 1 层 `StaticBody3D` 碰撞盒内（`sys_panel` 0.382m、`sonar_console` 0.333m、`ballast_log` 0.261m、`intercom` 0.259m、`hatch_b03/b02` 0.053m、三阀门 0.007m），因此**射线 `collision_mask` 必须严格等于 `2`（仅 layer 2）且 `collide_with_bodies=false`，绝不能包含 layer 1**；`verify()` 已对 `collision_mask==2`、`collide_with_areas==true`、`collide_with_bodies==false` 做静默断言。`valve_v05` 近墙站位注意：`(1.51, 0.02, -3.35)` 与灭火器碰撞盒（`(1.454, 0.61, -3.8)`，z 范围到 `-3.605`）在胶囊边界相接，建议使用有 0.05m 余量的 `(1.45, 0.02, -3.30)`（`verify()` 站位）或 `(1.50, 0.02, -3.30)`，不要用 `(1.51, 0.02, -3.53)`；GUI 探针在 `(1.45, -3.30)` 与 `(1.51, -3.35)` 均测得准星正常命中 `V-05 PURGE`（眼距约 0.39–0.46m）。`sys_panel` GUI 探针在 `(-0.85, 0.02, -3.45)` 站位确认 `SYS` 配电箱（绿/橙指示灯箱体）清晰位于视野中央、准星提示 `[E] SYS · 确认配电箱就绪` 自然出现，无穿墙/背面触发感。

| ID | 名称 | 坐标（Godot 世界） | 热区半径 | 验证站位（玩家中心） |
|---|---|---|---|---|
| `ballast_log` | `BALLAST LOG` | `(-1.408, 1.378, -2.552)` | 0.38 | `(-0.85, 0.02, -2.552)` |
| `intercom` | `INTERCOM` | `(-1.406, 1.398, -1.951)` | 0.36 | `(-0.85, 0.02, -1.951)` |
| `sonar_console` | `SONAR` | `(-1.48, 1.56, 0.75)` | 0.38 | `(-0.85, 0.02, 0.75)` |
| `sys_panel` | `SYS` | `(-1.51, 1.32, -4.168)` | 0.38 | `(-0.85, 0.02, -3.45)` |
| `valve_v03` | `V-03 OXYGEN` | `(1.777, 1.403, 3.58)` | 0.28 | `(1.45, 0.02, 3.45)` |
| `valve_v04` | `V-04 BALLAST` | `(1.777, 1.403, 0.75)` | 0.28 | `(1.45, 0.02, 0.75)` |
| `valve_v05` | `V-05 PURGE` | `(1.777, 1.403, -3.57)` | 0.28 | `(1.45, 0.02, -3.30)` |
| `hatch_b03` | `B-03` | `(0.0, 1.32, -3.839)` | 0.34 | `(0.0, 0.02, -3.45)` |
| `hatch_b02` | `B-02` | `(0.0, 1.32, 3.839)` | 0.34 | `(0.0, 0.02, 3.45)` |

`verify()` 对上表每项执行静默可达性断言：站位 1.76m/半径 0.255m 玩家胶囊与第 1 层碰撞无重叠（`intersect_shape`）、玩家中心到目标 ≤2.8m、将相机置于站位并 `look_at` 目标时 `find_target_from_camera()` 命中对应 ID。交互控制器的 `_physics_process` 仅在 `main.can_interact()` 为真时射线检测，且只在命中 ID 或 prompt 变化时调用 `hud.set_interact_prompt()`；每帧不构造提示字符串或 HUD 更新。

### HUD 与交互反馈

- 正常游玩（捕获态且非运镜）：准星在指向交互点时由 4×4 半透明点放大为 6×6 高亮青白点；准星下方显示 `[E] <名称> · <动作>` 胶囊提示（随主线状态更新动作文字）；右上角状态条显示 `压差 x.xx MPa`（>4.20 橙色警示 / ≤4.20 青绿安全）与一行当前目标；简报卡出现时提示条与准星高亮隐藏。
- 简报卡：右侧非阻断半透明 `PanelContainer`（正文宽 360，自动换行），标题 + 正文 + 「按 E / Esc 关闭」提示；不拦截鼠标/移动/视角；`Esc` 优先关卡片（不释放鼠标、不退出），`E` 同样关闭；`C` 开始运镜前会先关闭卡片。`COMPLETE` 后右上角目标变为「紧急排压完成 · 按 R 重置演练」并弹出解锁 toast。
- 准星/提示/卡片/状态条全部位于 `_hud_root` 下，运镜时随 `_hud_root` 整体隐藏；`preview`/CLI 模式完全不创建这些 UI（`enabled=false`、`visible=false`、`set_process(false)`），不污染 shots/bench。
- 所有 HUD 文本变化均为事件驱动（`set_interact_prompt`/`update_mission`/`show_briefing`/`hide_briefing`），`host._process` 仍只做 `Input.mouse_mode` 与 `reel.touring` 两次状态比较，无每帧分配。

### 程序化交互音效

- 仅正常游玩（`not cli_mode`）在 `interactions.setup()` 中创建子 `AudioStreamPlayer`（`volume_db=-8`）与 5 段内存 `AudioStreamWAV`（`click` 0.05s 咔哒、`deny` 0.16s 低沉拒绝、`vent` 0.30s 短嘶、`purge` 0.45s 较长吹除嘶声、`confirm` 0.18s 确认滴声）；格式 16kHz 单声道 16-bit，总内存约 35KB，不新增二进制资产，确定性 LCG 噪声 + 包络生成。CLI 模式下 `audio_enabled=false`，不创建播放器/WAV。
- `play_sfx(kind)` 先 `stop()` 再设 `stream` 并 `play()`；`shutdown()` 执行 `stop()`、`stream=null` 并清空 `_streams`；`main.quit_game()` 在 `await audio.shutdown()` 前调用 `interactions.shutdown()`，共享 2 次音频 mix 周期的排空窗口。实测正常模式连续播放全部音效后立即退出 3/3 次 0 泄漏；8 并发 CLI `check` 16/16 0 泄漏。

## 画质预设（feature/perf-tuning）

三档预设集中定义在 [quality.gd](../game/scripts/quality.gd)，默认启动 `QUALITY_ULTRA`，保持原视觉基线不变。`main.apply_quality(preset)` 同步调用 `lighting.apply_quality(preset)` 与 `player.apply_quality(preset)`；`player.low` 等价于 `preset == QUALITY_LOW`，供既有 DOF/运镜判断复用。

| 预设 | CLI | SSR | 体积雾 VF | TAA | 灯阴影 | 3D 目标宽度 | DOF | P 键 toast |
|---|---|---|---|---|---|---|---|---|
| `ULTRA`（默认） | `bench` | 开 | 开 | 开 | 仅原始 2 盏（主后顶 Omni + 手电 Spot） | 1600 | 允许 | 画质：极致（默认） |
| `HIGH` | `highbench` | 关 | 开 | 开 | 全部关闭 | 1600 | 允许 | 画质：高 |
| `LOW` | `lowbench` | 关 | 关 | 关 | 全部关闭 | 960 | 关闭 | 画质：性能（低分辨率） |

- **阴影恢复防误开**：`cabin_lighting.gd` 维护 `managed_lights`（31 盏场景灯 + 登记的隐藏手电 = 32 个灯节点）与 `shadow_lights`（仅记录初始 `shadow_enabled == true` 的灯：主后顶 Omni 与手电 Spot，共 2 盏）。`apply_quality()` 对每盏灯设置 `l.shadow_enabled = cfg.shadows and l in shadow_lights`：切回 `ULTRA` 时只恢复这 2 盏，绝不会把 32 盏灯全部开阴影；`register_light()` 只在登记时阴影已开启才加入 `shadow_lights`。
- **TAA 与分辨率**：`player.apply_quality()` 通过 `Viewport.use_taa` 切换 TAA；`apply_resolution()` 读取 `CONFIG[preset].target_width`，计算 `scaling_3d_scale = minf(1.0, target_width / max(1, win.size.x))`（1600×900 下 ULTRA/HIGH 为 1.0，LOW 为 0.6，即内部约 960×540）。LOW 还会立即关闭 lens 的 DOF，且 `physics_step()`/`camera_reel.compose()` 原有的 `not player.low` 判断阻止后续重新开启。
- **三档共同保留**：Film 全屏叠加、ReflectionProbe、SSAO、Glow、全部 31 盏场景可见灯（灯光数量/位置/能量不变，手电仅在 `F` 时可见）、全部 `*.gdshader` 与 cull 设置。
- **verify 断言**：`P` 键连续 3 次后必须回到 `ULTRA`；分别断言 HIGH/LOW/ULTRA 的 SSR/VF/TAA/`scaling_3d_scale`/DOF/`low` 状态；断言 `managed_lights.size() == 32`、`shadow_lights.size() == 2` 且含手电，并逐灯比对 `shadow_enabled`（ULTRA 仅 2 盏开、其他两档全关），防止阴影被误全开。`verify()` 的 stdout 行格式保持不变。
- **基准输出**：`benchmark()` 在原有 `BENCH (<宽>, <高>) avgFPS <v> p95ms <v> tris <v>` 行之前新增独立一行 `PRESET <NAME>`，不改变原行格式；三档 CLI 均不带前导 `--`（`bench`/`highbench`/`lowbench`）。

## Diegetic 声光反馈（方向 A Slice 1/2/3）

- **统一音频总线与静音**：`audio_controller` 创建 `Nautilus` bus（send `Master`）；`hull.ogg`、交互 5 段 SFX、4 个 diegetic 层全部路由其中。`M` 同时切 `AudioServer.set_bus_mute(bus_idx, muted)` 与 `stream_paused=muted`（并暴露 `muted`），HUD toast/verify 旧断言继续兼容；`shutdown()` 停止全部播放器、清 stream/缓存、复位 bus mute，再等待 2 次 mix 周期。4 个内存层（stress/vent/purge/ping）仅在 `enable_layers=true`（非 CLI）生成，总 227,200 B；`shutdown` 实测正常模式满载急退 3/3 0 泄漏，CLI 8 并发 16/16 0 泄漏。
- **雷达相位同步**：`radar.gdshader` 新增 `radar_phase=-1.0`（<0 走旧 `TIME*1.22`，>=0 用 CPU 绝对相位）与 `sonar_ping=0.0`（>0 才叠加扫线/扩散环）；`diegetic_controller` 以 `fposmod(phase+1.22*dt, TAU)` 累积，回绕当帧 `ping_count++`、`sonar_ping=1.0`、`audio.play_sonar_ping()`，之后按 `dt/0.65` 衰减；CLI 下冻结默认值且不写动态 uniform。
- **灯光与 Glow 编排**：`diegetic_controller` 计算 `pressure_norm`（3.68→0、5.22→1）、`alarm_target=clamp((pressure-4.20)/(5.22-4.20),0,1)`（上升 2.5/s、下降 0.6/s，<0.001 且目标为 0 时 snap 0）、`purge_pulse`（V-05 `changed=true` 置 1.0，按 `dt/2.0` 衰减）。`lighting.update_diegetic(pressure,stage,alarm,purge,dt)` 只调整以下倍率（不新建灯、不改数量、不改 `visible`/`shadow_enabled`/SSR/VF/ambient）：
  - `emergency`：`base(0.38/1.22) * (1 + 0.09*alarm*sin(TAU*0.55*t))`
  - `lower_red_lights`（R1–R6，base 0.245）：`1 + 0.05*alarm*sin(TAU*0.55*t+0.9)`
  - `sweep_lights`：active 时连续相位 `_sweep_phase += (0.65+0.32*alarm)*dt`，能量原公式 `* (1 + 0.04*alarm*sin(q*2.3+i))`；inactive 时逐项保持原 `q=scene_clock*0.65+i*2.17` 公式
  - `work_lamp`：`0.92 * (1 - alarm*0.035*(0.5+0.5*sin(t*9.3))*(0.6+0.4*sin(t*3.1+1.2)))`
  - `fill`/`edge`：仅 `power==true` 时 `base(0.52/0.79) * (1 - 0.06*alarm + 0.04*purge)`
  - `GlowGreen`：`1.85 * (1 - 0.16*alarm + 0.05*purge)`
  - `GlowCool`（`cold`）：`base_emission(3.85 if power else 0) * (1 - 0.03*alarm)`；`L` 关灯时 base=0 绝不误亮，albedo 仅由 `switch_power` 控制
- **基线约束**：`switch_power()` 拆分为更新 base 状态 + 写入最终值；`_diegetic_active==false`（CLI/preview）时与原实现逐值一致，确保 `L` 覆盖面和 `shots/red.png` 零回归；active 时在最新 base 上乘倍率（警报中按 L 不闪断）。`alarm=0` 且 `purge=0` 时所有受调灯光/材质精确回到 1.0 倍率（基线值），无浮点残留；`apply_quality(HIGH/LOW/ULTRA)` 仅经原路径管理 SSR/VF/shadow，`managed_lights==32`、`shadow_lights==2` 不变。`diegeticbench`（无横线 CLI）在 ULTRA benchmark 中激活 diegetic 灯光/雷达逻辑，但仍禁用 HUD 与新音频层，`PRESET`+`BENCH` 格式不变。
- **验收断言**：`verify()` 静默覆盖 `Nautilus` bus/静音、`radar_material` 默认与回绕 `sonar_ping==1.0`/`reset` 清零 `ping_count`、`glow_materials` 四标签齐全、CLI `lighting._diegetic_active==false`、模拟 active 下 alarm=1 各方向偏移、alarm=0/purge=0 精确回归、`L` 关灯 `cold==0` 且三档 shadow 集合仍仅 2 盏，测毕恢复基线。
- **Slice 3 Shader 联动**（零新增纹理采样；默认值下整段跳过，与旧基线逐像素等价；仅活跃模式由 `diegetic_controller` 按脏阈值写入）：

| Shader | uniform | 默认值 | 范围 | 联动来源与视觉意图 |
|---|---|---|---|---|
| `ocean.gdshader` | `purge_turbulence` | `0.0` | `[0,1]` | `clamp(max(purge_pulse, vent_pulse), 0, 1)`：V-04 泄压（0.45 起）/ V-05 吹除（1.0 起）期间复用现有 `h()`/`spray()` 增亮扰动海面与气泡；`0.0` 时 `if` 跳过 |
| `metal.gdshader` | `deck_alarm` | `0.0` | `[0,1]` | `alarm_level`：仅在 `if(deck||stripe)` 分支、`EMISSION` 后按 `TIME*3.45` 微调 `CLEARCOAT`（+≤0.06）与 `EMISSION`（≤×1.10）；仅 `Diamond`/`Stripe` 材质绑定 |
| `film.gdshader` | `alarm_vignette` | `0.0` | `[0,1]` | `alarm_level`：边缘 `smoothstep(.30,.86,radius)` 极微弱红橙暗角呼吸（中心视野不变，不遮挡 HUD） |

- **方向 C 预留接口与命名**：`interaction_controller.interacted(spot_id, changed)` 在每次交互结果返回后发出，`interactable_visuals: Dictionary = {}` 预留给未来节点绑定；`diegetic_controller.mission_reset()` 在 `reset()` 归零全部状态与 uniforms 后发出。未来 Blender 拆件约定命名 `Valve_V03_Wheel`/`Valve_V04_Wheel`/`Valve_V05_Wheel`/`Hatch_B03_Wheel`、`SysBulb_Green`/`SysBulb_Amber`/`SysBulb_Red`；既有 9 个交互点 ID/坐标/`Area3D` 层 2/射线层不变，`Glow*`/`Radar`/`Ocean`/`Metal`/`GaugeGlass` 材质 tag 不重命名。`diegeticbench` 同步驱动 Slice 1+2+3 全部联动（仍禁用 HUD 与新音频层）。

## HUD（hud.gd）

- `setup(main, not cli_mode)`：`enabled == false` 时仅设置 `visible = false`、`set_process(false)` 并直接返回，不创建任何 UI 节点；因此 `check`/`shots`/`bench`/`highbench`/`lowbench`/`reel`/`diegeticbench` 不会出现 HUD，也不会污染截图或压测。
- 正常游玩时构建：
  - 中心准星点（4×4 半透明，指向交互点时 6×6 高亮；仅在鼠标捕获且非运镜时可见）；
  - 准星下方交互提示胶囊（仅在命中交互点、鼠标捕获、非运镜且无简报卡时可见）；
  - 右上角任务状态条：`压差 x.xx MPa`（超标橙色 / 安全青绿）+ 当前目标（完成态为「紧急排压完成 · 按 R 重置演练」）；
  - 右侧非阻断简报卡：`BALLAST LOG` / `INTERCOM` / `SONAR` / `B-02` 等简报，标题 + 自动换行正文 + 「按 E / Esc 关闭」；
  - 左下角低不透明度 `PanelContainer` + `Label` 操作提示条：捕获态显示完整键位，释放态切换为「Click 恢复视角 · Esc 退出」；
  - 顶部居中 toast `PanelContainer`（1.6 秒后由绑定到面板的 `Tween` 自动隐藏；新 toast 会 kill 旧 Tween）：`L` 主照明/应急照明、`F` 手电开关、`M` 静音开关、`P` 画质：极致（默认）/画质：高/画质：性能（低分辨率）、`C` 开始/退出运镜、`Esc` 释放提示。
- 运镜期间 `_hud_root` 整体隐藏（准星与提示条），toast 仍可短暂显示；`_process` 只做 `Input.mouse_mode` 与 `reel.touring` 两次状态比较，无每帧分配；`_layout()` 在视口尺寸变化或文本变化时重排。
- 字体：`SystemFont` 回退列表 `PingFang SC` / `Hiragino Sans GB` / `Microsoft YaHei` / `SimHei` / `Noto Sans CJK SC` / `WenQuanYi Micro Hei` / `sans-serif`。目标平台缺中文字体时中文可能回退为方框，英文部分仍可读。

## Shader 与材质约定

[cabin_materials.gd](../game/scripts/cabin_materials.gd) 遍历 `cabin.glb` 下所有 `MeshInstance3D` 的每个表面，按表面材质的 `resource_name`（为空时退回节点名）分组覆写：

| 分组 / 判定 | 处理 |
|---|---|
| `Glow*` | 用 `GLOW_SETTINGS` 字典（`.get()` 防御查表）匹配 `GlowCool`/`GlowGreen`/`GlowHot`/`GlowBulb`，设置原材质的 `emission_enabled`/`emission`/`emission_energy_multiplier`；未知 `Glow*` 标签 `push_warning` 并保留原材质；`GlowCool` 材质作为 `cold` 传给 `cabin_lighting.gd`。 |
| `GaugeGlass` | [glass.gdshader](../game/glass.gdshader)，绑定 `grime = WALL_MAPS[0]`。 |
| `Radar` | [radar.gdshader](../game/radar.gdshader)，仅绑定 `radar_center`、`radar_radius`（**不绑定**它没有声明的 `grime`）。 |
| `Ocean` | [ocean.gdshader](../game/ocean.gdshader)，绑定 `grime = WALL_MAPS[0]` 与 7 个 porthole uniform。 |
| metal（`obj.name != "Markings"` 且 tag 不在 `Gasket`/`Stencil`/`Paper`/`Cord`） | [metal.gdshader](../game/metal.gdshader)，绑定 `sheet`/`bump`/`rough`/`m`/`r`/`tint`/`deck`/`stripe`/`grime` 与 3 个 `porthole_reflect_*`；`deck = (tag == "Diamond")`，`stripe = (tag == "Stripe")`；deck 用 `FLOOR_MAPS`，其余用 `WALL_MAPS`。 |
| 默认 | 不覆写（`Markings` 及被跳过的标签保留 glb 原材质）。 |
| 全屏 Film（非材质分组） | [film.gdshader](../game/film.gdshader) 由 [cabin_lighting.gd](../game/scripts/cabin_lighting.gd) 挂到全屏 `ColorRect`，`amount` 默认 1。 |

### Uniform 默认值与镜像规则

Shader 内写有默认值，同时 `cabin_materials.gd` 顶部用 `OCEAN_*` / `RADAR_*` / `METAL_*` 常量集中声明并显式 `set_shader_parameter()` 绑定；两处数值必须保持一致。**修改 `cabin.glb` 中舷窗或雷达几何后，必须同步更新常量与对应 shader 默认值。**

| Shader | uniform | 默认值 / 绑定值 | 说明 |
|---|---|---|---|
| metal | `porthole_reflect_z0` | `.746` | 甲板青色反光第 1 个 Z 锚点 |
| metal | `porthole_reflect_z1` | `2.235` | 第 2 个 Z 锚点 |
| metal | `porthole_reflect_x` | `.72` | X 偏移 |
| ocean | `porthole_z_front` | `2.23` | 前舷窗中心 Z（`world.z > threshold_front`） |
| ocean | `porthole_z_mid` | `-.746` | 中舷窗中心 Z |
| ocean | `porthole_z_aft` | `-2.235` | 后舷窗中心 Z（`world.z < threshold_aft`） |
| ocean | `porthole_threshold_front` | `0.0` | 前后分段阈值 |
| ocean | `porthole_threshold_aft` | `-1.48` | 前后分段阈值 |
| ocean | `porthole_center_y` | `1.565` | 舷窗中心 Y |
| ocean | `porthole_radius` | `.453` | 舷窗半径 |
| radar | `radar_center` | `vec2(-.75, 1.61)` | 等价于原式 `(-pos.z + .75, pos.y - 1.61)` |
| radar | `radar_radius` | `.363` | 雷达半径 |

约定与注意事项：

- `ocean.gdshader` 保留原有的分段阈值语义（`z > 0` → 前舷窗；`z < -1.48` → 后舷窗；其余 → 中舷窗），**不要**改成“按最近舷窗中心选择”：最近邻会在 `[-1.4905, -1.48)` 区间选中不同舷窗，改变画面。
- `radar.gdshader` 的新公式 `(vec2(-pos.z, pos.y) - radar_center) / radar_radius` 与原式位级等价。
- 纯清理/参数化分支必须保持视觉零变化；验证方式为 `--fixed-fps 60` 下对基线与改动分支各跑一次 `shots`，逐像素对比。`feature/shaders-polish`（`41fce51`）实测 7 张图 mean abs diff ≤ 0.0002、最大像素差 0–3、无像素差 > 2，与重复运行同一基线代码的噪声水平一致。

## 导出预设与跨平台构建（feature/export-crossplatform）

[game/export_presets.cfg](../game/export_presets.cfg) 保留既有 Windows 预设并新增 macOS / Linux 预设。三份预设均可被 Godot 加载并被 `--export-release <preset>` 识别；本机 `export_templates/` 为空，实际产出安装包前需安装匹配的 Godot 4.7 官方导出模板（模板二进制不入版本库）。

| 预设 | platform | 输出路径 | 模板来源 | 关键设置 |
|---|---|---|---|---|
| `[preset.0]` Windows | `Windows Desktop` | `../Nautilus.exe` | `custom_template/release="../work/template.exe"`（未入库；可清空后使用官方模板） | 既有配置保持不变：`x86_64`、`embed_pck=true`、`application/export_angle=2` |
| `[preset.1]` macOS | `macOS` | `../Nautilus-macOS.zip` | 自定义模板留空，使用官方 `macos.zip` | `binary_format/architecture="universal"`、bundle id `com.nautilus.ballast03`、`codesign/codesign=0`、`notarization/notarization=0`（无证书环境不启用签名/公证） |
| `[preset.2]` Linux | `Linux` | `../Nautilus-Linux.x86_64` | 自定义模板留空，使用官方 Linux 模板 | `binary_format/architecture="x86_64"`、`embed_pck=true`、`debug/export_console_wrapper=0`、S3TC/BPTC 纹理格式 |

`work/build.py` 字体加载（`_load_font(env_var, candidates, label)`，纯 Python 可单测）：

- 优先读取环境变量 `NAUT_FONT_DISPLAY` / `NAUT_FONT_MONO` 指向的字体文件并调用 `b.data.fonts.load()`；加载失败时打印告警并继续。
- 否则按当前平台优先顺序探测候选路径：Windows 为 `C:/Windows/Fonts/impact.ttf`（Impact）、`C:/Windows/Fonts/consolab.ttf`（Consolas Bold）及 Arial Bold/Courier New Bold 后备；macOS 为 Impact / Arial Bold / Menlo / SF Mono 等常见位置；Linux 为 DejaVu Sans Condensed Bold / Liberation Sans Bold / DejaVu Sans Mono Bold 等。
- 全部候选不存在或加载失败时打印清晰提示并返回 `None`；`label()` 保持原逻辑 `d.font = f or font`，在 `None` 时回退 Blender 内置默认字体，不崩溃。
- 未改动任何几何生成逻辑，`work/finish.py` 未修改；实际重跑仍需要 Blender 5.2 LTS。

## 已知限制

1. **GUI 退出 `7 RIDs of type "Texture"` 告警（Godot 4.7.2 引擎级，已定位根因）**：
   - **现象**：GUI 模式退出时打印 `WARNING: 7 RIDs of type "Texture" were leaked.`（`rendering_device.cpp` 收尾阶段）；headless 模式无此告警。
   - **根因**：测试 Agent 只读二分定位为 Godot 4.7.2 引擎 `ReflectionProbe` / `ReflectionAtlas` 退出清理缺失——RD 后端在 `LightStorage::_reflection_atlas_clear()` 泄漏 6 个 cubemap `color_views` + 1 个 `color_buffer`，合计 7 个 Texture RID。触发范围为 RD 后端（Metal Forward+ / Mobile 与 Vulkan Forward+ 均复现；OpenGL3 Compatibility 不复现）。
   - **影响范围**：仅在退出时产生 WARNING，进程退出码仍为 0，不影响运行帧循环与画面/性能；多探针或同一进程内重复创建/销毁固定为 7 个 RID，不累计。
   - **上游跟踪**：Godot issue [#122498](https://github.com/godotengine/godot/issues/122498)；修复 PR [#124743](https://github.com/godotengine/godot/pull/124743)（目标 milestone Godot 4.8，当前 4.7.2.stable 尚未包含）。
   - **项目侧策略**：不在项目代码中删除 `ReflectionProbe` 或改 `UPDATE_ALWAYS` 等方式绕过（会改变既有反射行为且无必要）；升级到包含修复的 Godot 4.8+ 后该告警自然消除。音频/ObjectDB 退出泄漏已在 `feature/input-hud`（`c6414f2` 的 2 次 `AudioServer` mix 周期排空）中修复，与本告警无关。
2. **导出预设与模板**：[game/export_presets.cfg](../game/export_presets.cfg) 已包含 Windows、macOS、Linux 三端预设（详情见上节）；macOS/Linux 使用本机已安装的官方导出模板，Windows 仍可选用未入库的 `work/template.exe` 或清空后用官方模板；仓库不包含任何导出模板二进制，未安装模板时无法直接产出安装包。
3. **`L` 键照明范围**：`cabin_lighting.gd::switch_power()` 目前只切换部分灯组——`lights` 数组可见性（3 盏主顶灯 + fill + edge）、`emergency` 6 盏能量（0.38 ↔ 1.22）、`GlowCool` 自发光亮度（3.85 ↔ 0）与底色、`Environment.ambient_light_energy`（0.079 ↔ 0.054）。扫灯 `sweep_lights`（3 盏 `SpotLight3D`）、工作灯 `work_lamp`、舷窗 rim 灯、暖色辅灯与指示灯等保持常亮/原行为，属后续照明系统扩展点。
4. **Blender 生成器跨平台**：[work/build.py](../work/build.py) 已支持 `NAUT_FONT_DISPLAY` / `NAUT_FONT_MONO` 环境变量、按平台优先级探测候选字体以及 Blender 内置默认字体回退，不再硬编码 Windows 字体；实际重跑仍需要 Blender 5.2 LTS，且运行前需按资产约定获取锁并提交手工修改。
5. **中文 HUD 字体**：依赖操作系统字体回退，未内置字体资产；无 CJK 字体的平台可能显示方框。
6. **资产协作**：`Pressure.blend`、`game/cabin.glb` 与贴图未启用 Git LFS，禁止并行修改；规则见 [ROADMAP.md](ROADMAP.md)。
