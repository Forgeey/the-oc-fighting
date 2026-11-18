# 战斗地图Shader实验计划与入门指南

更新：2026-11-16。代码路线为局部投影网格＋视差纸片；以下步骤围绕现有实现展开。

## 1. 先理解数据，再修改渲染

阅读[运行与参数](../说明/地图运行与参数说明.md)，按F检查全地图、R恢复战斗机位、T检查竖直斜墙、V比较采样。确认地图母稿与参考视窗不同，当前角色是静态参考而非玩法对象。

依次阅读：

1. `res://scripts/city_map.gd`：清单装配、16个网格和13个纸片的分工、层序。
2. `res://scripts/map_camera.gd`：输入机位、共享渲染机位、有限地面约束。
3. `res://scripts/parallax_card.gd`：纸片Z到视差系数的转换。
4. `res://scripts/plane_projection.gd`：一般平面、世界投影、单应矩阵和裁切。
5. `res://scripts/projective_plane.gd`：有效多边形网格、包围框和采样设置。
6. `res://shaders/projective_mesh.gdshader`：顶点位置和投影UV权重。
7. `res://scripts/texture_bank.gd`、`res://tests/test_city_map.gd`：采样缓存与验证。

## 2. 最小修改顺序

- 先修改一个纸片Z，观察视差但保持默认机位的原图定位。
- 再修改一面测试墙的世界点/法线，并同步它的预绘参考多边形；不随意对正式美术换法线。
- 使用`scenes/slanted_wall_demo.tscn`验证竖直非轴对齐墙体；再用纯数学测试验证倾斜平面。
- 在同一机位比较三种采样；不要同时改纹理、相机速度、分辨率和过滤后再猜原因。
- 做完局部试验后运行资源、导出像素及GDScript测试，再抓实际GPU画面。

## 3. 验证入口

项目目录执行：

```powershell
node .\tools\verify_project_layout.cjs
node .\tools\verify_city_exports.cjs
& 'D:\Program Files\Godot\Godot_v4.7-stable_win64.exe' --headless --path . --script res://tests/test_city_map.gd
```

截图应运行同一测试但启用实际渲染后端，并附`-- --capture-dir=绝对输出目录`。日志中的测试失败需修复；纯无头模式不验证纹理视觉结果。

## 4. 扩展前明确约束

- 新地图不是只换图片路径：要先建立自己的全貌、参考机位、平面和深度清单。
- 顶面、背面、内部需要实际素材；自动生成不可见表面不在当前范围。
- UI只支持固定朝向/固定Z相机。要增加相机前后或旋转，应同时改纸片映射、世界裁切、有效覆盖和测试。
- 当前作者层序不能解决所有物体穿插。若增加正式斜墙遮挡，应先定义人物与墙的排序规则。
- 相机改变可影响构图，但不应改变逻辑碰撞/攻击距离。玩法接入应单独设计。

[美术规范](../方案/格斗地图Aseprite分层绘制与交付规范.md) · [空间计算](../说明/伪3D空间假设、参数与计算说明.md)
