class_name FighterProjectile
extends Node2D
## 推进投射物运动、落地派生和命中事件；实际扣血由战斗系统接入 hit。

signal hit(hitbox: FrayHitbox2D)

## 生成时由角色状态传入；场景不反向引用包含自身的定义资源。
var definition: FighterProjectileDefinition
var source: Object
var direction: int = 1
var elapsed_frames: int = 0
var velocity := Vector2.ZERO
var _acceleration := Vector2.ZERO
var _ground_casts: Array[ShapeCast2D] = []
var _next_hit_frames: Dictionary = {}

@onready var attackbox: FrayHitbox2D = $Attackbox


## 绑定攻击框所有者、按朝向翻转，载入初速度/加速度。
func _ready() -> void:
	attackbox.source = source
	scale.x *= direction
	velocity = Vector2(definition.speed * direction, definition.vertical_speed)
	_acceleration = Vector2(definition.acceleration.x * direction, definition.acceleration.y)
	# 配置投掷物有落地放置物时创建地面检测。
	if definition.ground_projectile != null:
		_create_ground_casts()
	attackbox.hitbox_entered.connect(_try_hit)
	process_physics_priority = 60


## 计算投掷物运动轨迹、控制投掷物销毁
func _physics_process(delta: float) -> void:
	var motion := velocity * delta + _acceleration * delta * delta * 0.5
	velocity += _acceleration * delta
	# 判断是否落地，不落地则推进生命周期
	if _try_land(motion):
		return
	global_position += motion
	elapsed_frames += 1
	# 计算投掷物生命周期
	if elapsed_frames >= definition.lifetime_frames:
		_finish()
		return
	# 命中即销毁的投射物只处理进入信号；只有持续效果需要重复采样。
	if not definition.destroy_on_hit and definition.hit_interval_frames > 0:
		for target in attackbox.get_overlapping_hitboxes():
			_try_hit(target)


## Fray 已完成类型与同源过滤；普通波命中消失，持续判定按目标限制频率。
func _try_hit(target: FrayHitbox2D) -> void:
	if definition.destroy_on_hit:
		_finish()
		hit.emit(target)
		return
	if definition.hit_interval_frames > 0:
		# 同一角色的多个受击框共享冷却；无来源的独立框使用自身身份。
		var key := target.source.get_instance_id() if is_instance_valid(target.source) else target.get_instance_id()
		if elapsed_frames < int(_next_hit_frames.get(key, 0)):
			return
		_next_hit_frames[key] = elapsed_frames + definition.hit_interval_frames
	hit.emit(target)


## 仅落地派生启用查询；沿用编辑的攻击形状，不要求改投射物场景。
func _create_ground_casts() -> void:
	for child in attackbox.get_children():
		if child is CollisionShape2D:
			var cast := ShapeCast2D.new()
			cast.shape = child.shape
			cast.enabled = false
			# 地面查询使用地图实体层，与攻击框的受击框层分开。
			cast.collision_mask = 1
			cast.margin = 0.001
			child.add_child(cast)
			if source is CollisionObject2D:
				cast.add_exception(source)
			_ground_casts.append(cast)


func _try_land(motion: Vector2) -> bool:
	if definition.ground_projectile == null:
		return false
	for cast in _ground_casts:
		if (cast.get_parent() as CollisionShape2D).disabled:
			continue
		cast.target_position = cast.global_transform.basis_xform_inv(motion)
		cast.force_shapecast_update()
		for index in cast.get_collision_count():
			if cast.get_collider(index) is Fighter:
				continue
			if cast.get_collision_normal(index).dot(Vector2.UP) < 0.7:
				continue
			var spawn := definition.ground_projectile
			var projectile := spawn.projectile_scene.instantiate() as FighterProjectile
			projectile.definition = spawn
			projectile.source = source
			projectile.direction = direction
			var offset := Vector2(spawn.spawn_offset.x * direction, spawn.spawn_offset.y)
			projectile.position = get_parent().to_local(cast.get_collision_point(index) + offset)
			# 延迟加入，避免新投射物在本次更新中继续推进。
			get_parent().add_child.call_deferred(projectile)
			_finish()
			return true
	return false


## 延迟销毁前关闭信号，避免同一物理步多个接触重复结算。
func _finish() -> void:
	attackbox.set_block_signals(true)
	set_physics_process(false)
	queue_free()
