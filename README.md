# Nautilus · B-03 压载控制舱

第一人称潜艇场景样板，使用 Godot 4.7 稳定版和 Blender 5.2 LTS 制作。

## 运行

用 Godot 4.7 导入本仓库的 game/project.godot，等待首次导入完成，按 F5 运行。
游戏直接使用随仓库提供的 game/cabin.glb、贴图和环境音，运行时无需 Blender。
导出 Windows 版本时可自行在本机放置匹配版本的 work/template.exe，或在导出预设中清空自定义发行模板路径并使用已安装的官方模板。

WASD 行走，鼠标环视，右键近看，Shift 快走。C 播放或退出运镜，L 切换照明，F 开关手电，M 静音，P 切换性能模式，F11 全屏，Esc 返回或退出。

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

## 资产

- Pressure.blend 是可编辑场景。修改几何后请同步导出 game/cabin.glb。两种二进制文件都不便合并，请先协调编辑时间。
- work/build.py 和 work/finish.py 用于从头生成几何，依赖 Windows 系统的 Impact 和 Consolas Bold 字体。运行生成器会覆盖 Pressure.blend 和 game/cabin.glb，请先提交手工修改。
- 金属贴图来自 Poly Haven 的 [Metal Plate](https://polyhaven.com/a/metal_plate) 和 [Metal Plate 02](https://polyhaven.com/a/metal_plate_02)，使用 [CC0](https://polyhaven.com/license)。
- game/hull.ogg 为 Sound 生成并经过均衡、增益和循环处理的环境音。
- Godot 采用 MIT 许可，见 [许可文本](work/GODOT-LICENSE.txt) 和 [第三方许可清单](https://github.com/godotengine/godot/blob/4.7-stable/COPYRIGHT.txt)。
