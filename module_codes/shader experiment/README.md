# 城市格斗地图：网格投影与分层视差

更新：2026-11-16。本项目仅保留一套实现：**局部投影网格＋Parallax2D纸片层**。用途是检查完整城市地图的透视、景深、像素采样和格斗画面比例，不是完整格斗游戏。

## 启动

在Godot中打开`project.godot`，按F5。主场景为`res://scenes/city_map.tscn`，输出1280×720。

- A/D：平移；W/S：相机高度；+/-：显示倍率。
- R：复位；F：整张地图；Tab：母稿原图参照。
- V：切换三种像素采样模式；T：显示任意朝向竖直斜墙标定样例。
- P：角色/影子开关；G：战斗线；U：操作界面。

建筑和地面采用局部MeshInstance2D，背景与纸片景物使用Parallax2D；墙面片段Shader不生成世界射线。两名角色是独立静态比例参考，未接入战斗逻辑。支持平面朝向标定，但不自动恢复背墙、屋顶或任意三维遮挡。

## 项目结构

```text
scenes/       城市主场景、斜墙校验场景
scripts/      相机、通用平面、视差纸片、纹理缓存和场景装配
shaders/      顶点投影与投影UV采样
sprites/      完整地图母稿、标定、合成预览
  city_map/   29张分层PNG、manifest.json
  地图.aseprite
  地图.制作记录.json
tests/        投影、共边、采样、斜墙与近裁切测试
tools/        导出、清单生成、像素验证、项目链接验证
docs/         当前实现的制作规范、操作说明和研究计划
```

[文档入口](docs/README.md) · [地图制作规范](docs/方案/格斗地图Aseprite分层绘制与交付规范.md) · [接入说明](docs/说明/城市地图分层伪3D接入与操作.md)

## 复测

在本目录执行（Godot安装位置可替换）：

```powershell
node .\tools\verify_project_layout.cjs
node .\tools\verify_city_exports.cjs
& 'D:\Program Files\Godot\Godot_v4.7-stable_win64.exe' --headless --path . --script res://tests/test_city_map.gd
```

实际截图/慢移序列需要启用渲染后端运行同一测试，附用户参数`-- --capture-dir=绝对输出目录`。无头数值测试不能代替动态视觉验收。构建配置显式包含运行JSON清单；发布时请从当前源码重新导出。
