class_name FireballState
extends FighterState
## 单次施放流程；发射后的波独立于角色状态存在。

var _facing: int


func _enter_impl(args: Dictionary) -> void:
	super(args)
	_facing = fighter_input.facing_dir
	_apply_frame()


func _apply_frame() -> void:
	if elapsed_frames >= state_definition.total_frames:
		return
	for spawn in state_definition.projectile_spawns:
		if elapsed_frames == spawn.spawn_frame:
			_spawn_projectile(spawn)


## 先设置来源与出生变换，再挂入角色所在的战斗节点。
func _spawn_projectile(spawn: FighterProjectileDefinition) -> void:
	var projectile := spawn.projectile_scene.instantiate() as FighterProjectile
	var offset := spawn.spawn_offset * Vector2(_facing, 1.0)
	projectile.definition = spawn
	projectile.source = fighter
	projectile.direction = _facing
	projectile.position = fighter.get_parent().to_local(fighter.global_position + offset)
	fighter.get_parent().add_child(projectile)
