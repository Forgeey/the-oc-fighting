class_name FighterProjectileDefinition
extends Resource
## 一次投射物生成的静态配置，集中保存生成安排与飞行参数。

@export var projectile_scene: PackedScene
@export var spawn_offset := Vector2(80.0, -60.0)
@export_range(0, 600) var spawn_frame: int = 12
@export_range(1, 600) var lifetime_frames: int = 120
@export var speed: float = 600.0
## 初始竖直速度，像素／秒；负数向上。水平初速仍由 speed 定义。
@export var vertical_speed: float = 0.0
## 像素／秒²；x 随发射朝向镜像，y 正值向下。零向量保持匀速。
@export var acceleration := Vector2.ZERO

## 落地时生成的新投射物并结束自身；空表示不检测地面。投射物均可穿墙。
## 使用子定义的 spawn_offset（相对地面接触点），忽略其 spawn_frame；勿循环引用。
@export var ground_projectile: FighterProjectileDefinition
## 地面持续判定可关闭命中销毁，并将速度／加速度设为零。
@export var destroy_on_hit: bool = true
## 0 只在进入时命中；正值按逻辑帧对持续重叠目标重复发送 hit。
@export_range(0, 600) var hit_interval_frames: int = 0
