class_name FighterProjectileDefinition
extends Resource
## 一次投射物生成的静态配置，集中保存生成安排与飞行参数。

@export var projectile_scene: PackedScene
@export_range(0, 600) var spawn_frame: int = 12
@export var spawn_offset := Vector2(80.0, -60.0)
@export var speed: float = 600.0
@export_range(1, 600) var lifetime_frames: int = 120
