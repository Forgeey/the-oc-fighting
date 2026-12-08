class_name FighterProjectile
extends Node2D
## 推进波的飞行，由攻击框接触信号处理命中与地图碰撞。

## 生成时由角色状态传入；场景不反向引用包含自身的定义资源。
var definition: FighterProjectileDefinition
var source: Object
var direction: int = 1
var elapsed_frames: int = 0

@onready var attackbox: FrayHitbox2D = $Attackbox


func _ready() -> void:
	attackbox.source = source
	scale.x *= direction
	attackbox.hitbox_entered.connect(_on_hitbox_entered)
	attackbox.body_entered.connect(_on_body_entered)
	process_physics_priority = 60


func _physics_process(delta: float) -> void:
	global_position.x += definition.speed * direction * delta
	elapsed_frames += 1
	if elapsed_frames >= definition.lifetime_frames:
		_finish()


## Fray 已完成类型与同源过滤，首个合法受击框结束本次飞行。
func _on_hitbox_entered(_hitbox: FrayHitbox2D) -> void:
	_finish()


## 角色实体只负责地图运动，命中角色仍以其受击框为准。
func _on_body_entered(body: Node2D) -> void:
	if not body is Fighter:
		_finish()


## 延迟销毁前关闭信号，避免同一物理步多个接触重复结算。
func _finish() -> void:
	attackbox.set_block_signals(true)
	set_physics_process(false)
	queue_free()
