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
└── HUD (CanvasLayer, layer=10, visible=false, game/scripts/hud.gd)
```

除 `Audio`（自身即播放器）与 `HUD`（自身即 `CanvasLayer`）外，其余节点是纯控制器；它们在 `setup(host)` 中把模型、灯光、碰撞体、`CharacterBody3D` 玩家、`Camera3D` 等 3D 节点直接 `add_child` 到 `Ballast`，以保持与原单脚本版本一致的可视节点顺序和渲染结果。控制器节点本身不承载 3D 变换。

## 模块职责

| 文件 | 职责 |
|---|---|
| [main.gd](../game/scripts/main.gd) | 入口与编排：持有各模块引用，决定初始化顺序与 CLI 模式分发；维护 `preview`/`record`/`cli_mode` 状态；负责 `InputMap` 输入分发、两段式 `Esc`、全屏切换、鼠标捕获切换、统一退出 `quit_game()` 与窗口关闭接管。 |
| [quality.gd](../game/scripts/quality.gd) | 三档画质预设集中配置：`QUALITY_ULTRA`/`QUALITY_HIGH`/`QUALITY_LOW` 枚举、循环顺序 `ORDER`、预设名 `NAME`、HUD 文案 `LABEL` 与 `CONFIG`（SSR/体积雾/TAA/灯阴影/3D 目标宽度/DOF）。 |
| [cabin_materials.gd](../game/scripts/cabin_materials.gd) | 实例化 `cabin.glb` 并挂到根节点；遍历 `MeshInstance3D` 各表面，按材质名分组覆写（`Glow*` 查表与自发光、`GaugeGlass`、`Radar`、`Ocean`、metal），绑定 Shader uniform；返回 `GlowCool` 材质供照明切换使用；顶部集中声明模型锚点常量。 |
| [cabin_lighting.gd](../game/scripts/cabin_lighting.gd) | 创建 `Environment`、`CameraAttributesPractical`（lens）、全部 `OmniLight3D`/`SpotLight3D`、全屏 Film `ColorRect`、`ReflectionProbe`；提供 `switch_power()`（`L` 键）、`sweep_step(dt)` 扫灯动画，以及 `register_light()`/`apply_quality()`（按预设切换 SSR/体积雾与阴影，仅恢复原始阴影灯集合）。 |
| [cabin_collisions.gd](../game/scripts/cabin_collisions.gd) | 创建舱体、地板/天花板、侧壁与工作台/控制台的静态 `StaticBody3D` + `BoxShape3D` 碰撞盒（`block()`）。 |
| [player_controller.gd](../game/scripts/player_controller.gd) | 创建 `CharacterBody3D` 胶囊玩家、`Camera3D`、手电 `SpotLight3D`；处理鼠标视角、WASD/Shift 移动（`InputMap` 动作）、右键近看（DOF 与 FOV）；`apply_quality()` 切换 TAA、3D 目标宽度与 DOF，`apply_resolution()` 按当前预设计算缩放；`low` 为 `preset == QUALITY_LOW` 的只读属性。 |
| [camera_reel.gd](../game/scripts/camera_reel.gd) | 20 秒运镜：`start()`/`end()`/`step(dt)`/`compose()`/`dolly()`；保存并恢复相机、FOV、手电、照明状态与 lens DOF；`record`（`reel` 参数）模式下结束时调用 `main.quit_game()`。 |
| [audio_controller.gd](../game/scripts/audio_controller.gd) | 继承 `AudioStreamPlayer`；加载并循环播放 `hull.ogg`、0.9 秒淡入、`toggle_mute()`（`stream_paused`）、`shutdown()`（停播清空并等待 2 次音频 mix 周期）。 |
| [debug_tools.gd](../game/scripts/debug_tools.gd) | CLI 自测与调试：`verify()`、`shots()`、`benchmark()`，以及 `dispatch()`/`press_key()` 输入模拟辅助；`verify()` 全程只输出 4 行 `check ...` 与 `checks failed <n>`，其余断言（含三档画质与阴影恢复）静默计数；`benchmark()` 在原有 `BENCH ...` 行前输出 `PRESET <NAME>` 行；`shots()` 按序校验 `NAUT_SHOTS`（空值 / 普通文件 / 目录创建失败均打印清晰错误并 `quit_game(1)`，普通文件在创建目录前拦截，不输出误导性的 `(error 0)`，已存在目录直接复用，不存在则递归创建）。 |
| [hud.gd](../game/scripts/hud.gd) | `CanvasLayer` HUD：中心准星、左下操作提示条、顶部短时 toast；仅正常游玩启用，所有 CLI/preview 模式禁用；系统字体回退。 |

## 启动初始化顺序与每帧流程

`main.gd::_ready()` 的顺序与原始单脚本实现保持一致：

1. `get_tree().auto_accept_quit = false`，由 `main` 接管窗口关闭请求。
2. `materials.apply(self)`：加载 `cabin.glb` 并完成材质覆写，返回 `GlowCool` 材质作为 `cold`。
3. `lighting.setup(self, cold)`：Environment、lens、灯光、Film 层与 ReflectionProbe。
4. `collisions.setup(self)`：静态碰撞盒。
5. `player.setup(self, lighting.env, lighting.lens)`：玩家胶囊、相机、手电、分辨率监听。
6. `lighting.register_light(player.lamp)` 将手电登记进灯光管理（原始阴影灯集合），随后 `apply_quality(QUALITY_ULTRA)` 应用默认画质（与基线状态完全一致）。
7. `reel.setup(self, player.cam, lighting.lens, lighting, player, record)`：运镜引用与 `record` 标记。
8. `audio.setup()`：加载 `hull.ogg`、循环播放、0.9 秒淡入到 -2.5 dB。
9. `debug_tools.setup(self, lighting, player, audio, reel)`。
10. `hud.setup(self, not cli_mode)`：`cli_mode` 为真时不构建 UI、不可见且关闭处理。
11. 模式分发（优先级从高到低）：`reel` → `check` → `bench`/`highbench`/`lowbench`（分别应用 ULTRA/HIGH/LOW 预设）→ `shots` → 正常游玩（设置鼠标捕获并 `hud.sync_state()`）。

每帧：

- `_process(dt)`：`lighting.sweep_step(dt)`，随后 `reel.step(dt)`。
- `_physics_process(dt)`：`preview` 或 `reel.touring` 为真时直接返回，否则 `player.physics_step(dt)`。

状态变量：

- `cli_mode`：用户参数包含 `shots`/`check`/`bench`/`highbench`/`lowbench`/`reel` 任一 → 禁用 HUD，进入预览/工具流程。
- `preview`：初始等于参数含 `shots`；各 CLI 模式分支中置为 `true`，用于在输入与物理层屏蔽玩家操作。
- `record`：参数含 `reel`。

## 统一退出与音频排空约定

- 所有退出路径都走 `main.quit_game(code := 0)`：
  - `Esc` 第二次按下（鼠标未捕获且非运镜）；
  - 窗口关闭（`NOTIFICATION_WM_CLOSE_REQUEST`）；
  - `check`/`shots`/`bench`/`highbench`/`lowbench` 完成（`check` 退出码为失败断言数，`shots` 失败也汇总非零）；
  - `reel` 运镜录制结束。
  - `_quitting` 标志防止重入。
- `quit_game()` 先 `await audio.shutdown()`，再 `get_tree().quit(code)`。
- `audio.shutdown()`：`stop()`、`stream = null`，然后等待 **2 次 `AudioServer` mix 周期**（通过 `AudioServer.get_time_since_last_mix()` 回落判定发生了新的 mix；`SHUTDOWN_TIMEOUT_MS = 1000` 兜底）后才返回。
- 原因：`hull.ogg` 的 Ogg 播放实例（`OggPacketSequence`、`AudioStreamOggVorbis`、`AudioStreamPlaybackOggVorbis`、`OggPacketSequencePlayback`）及 `res://hull.ogg`、`res://hull.ogg::OggPacketSequence_*` 由音频线程持有；不等音频线程处理停播就退出会打印 `ObjectDB instances were leaked at exit` / `resources still in use at exit`。固定 0.25 秒等待在 CPU 竞争下会偶发失败，因此**不要改回固定延时**。
- 实测现状：headless 单进程与 8 并发 `check` 均 0 泄漏；GUI 退出仅剩「已知限制」记录的 Godot 4.7.2 引擎级 ReflectionAtlas 纹理 RID 告警（固定 7 个 Texture RID，非项目代码泄漏）。

## InputMap 动作表

定义在 [game/project.godot](../game/project.godot) 的 `[input]` 段，全部 `deadzone = 0.2`。移动动作按 `physical_keycode` 绑定（不受键盘布局影响），其余键盘动作按 `keycode` 绑定：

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

`player_controller.gd` 使用 `Input.get_action_strength()`（WASD）与 `Input.is_action_pressed()`（`sprint`/`zoom`）；`main.gd` 使用 `event.is_action_pressed()` 分发按键。除 [debug_tools.gd](../game/scripts/debug_tools.gd) 构造模拟输入事件外，脚本中不再硬编码 keycode。

## 输入状态机

- `preview == true` 时 `handle_input()` 直接返回，CLI 模式不响应任何输入；此时 HUD 也处于禁用状态。
- 键盘事件（`pressed && !echo`）按固定顺序判定：
  1. `toggle_mute`（M）：切换 `audio.stream_paused` 并 toast。**任何状态**都可触发（包括运镜中）。
  2. `toggle_fullscreen`（F11）：切换窗口/全屏并延迟调用 `apply_resolution()`。**任何状态**都可触发，不打断运镜。
  3. `reel.touring == true`（运镜中）：仅 `toggle_tour`（C）、`back_or_quit`（Esc）、`exit_tour`（Space）调用 `reel.end()` 并 toast「退出运镜」；其余按键（WASD、Shift、L、F、P、Tab 等）直接忽略，既不退出运镜也不触发自身功能。
  4. 非运镜：`toggle_tour`（C）→ `reel.start()` + toast「开始运镜」；`toggle_perf`（P）→ `cycle_quality()`（ULTRA → HIGH → LOW → ULTRA）并 toast 当前档位；`back_or_quit`（Esc）→ `handle_back()`；`toggle_flashlight`（F）；`toggle_lights`（L）；`release_mouse`（Tab）→ `Input.mouse_mode = MOUSE_MODE_VISIBLE`。
- 运镜状态 `reel.touring` 由 [camera_reel.gd](../game/scripts/camera_reel.gd) 维护：`dolly(t)` 持续 20 秒后自动 `end()`；`end()` 恢复 `saved_cam`、`cam.fov = 61`、手电可见性、照明电源与 lens DOF 参数。
- `Esc` 两段式（`handle_back()`）：
  - 运镜中：先由运镜分支 `reel.end()` 退出运镜，不退出程序；
  - 非运镜且 `Input.mouse_mode == MOUSE_MODE_CAPTURED`：切换为 `MOUSE_MODE_VISIBLE`，HUD 提示条切到释放态并弹出 toast「按 Esc 再次退出 / 点击继续漫游」；
  - 非运镜且鼠标未捕获：`quit_game()` 干净退出。
- 鼠标与视角（非运镜）：任意鼠标键按下 → `MOUSE_MODE_CAPTURED`；仅捕获态下 `InputEventMouseMotion` 驱动 `player.look()`。`Tab` 只负责释放，不切换回捕获；点击鼠标恢复捕获。
- 画质切换（`P`）只在非运镜状态生效；运镜中 `P` 与其他非退出键一样被忽略。默认启动与 `bench` 使用 `ULTRA`，`highbench` 使用 `HIGH`，`lowbench` 使用 `LOW`（详见下节）。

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

## HUD（hud.gd）

- `setup(main, not cli_mode)`：`enabled == false` 时仅设置 `visible = false`、`set_process(false)` 并直接返回，不创建任何 UI 节点；因此 `check`/`shots`/`bench`/`highbench`/`lowbench`/`reel` 不会出现 HUD，也不会污染截图或压测。
- 正常游玩时构建：
  - 中心 4×4 半透明准星点（仅在鼠标捕获且非运镜时可见）；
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
