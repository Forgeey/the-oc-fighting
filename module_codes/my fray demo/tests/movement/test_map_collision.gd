extends Node
## 使用真实地图墙体检查尺寸、偏移和地图编辑对贴墙位置的影响。
var checks := 0
var failures := 0
var fighter: Fighter


func _ready() -> void:
	_run.call_deferred()


func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
	print("PASS: " if value else "FAIL: ", label)


func step(axis: float, count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		fighter._movement.step_grounded(axis, 1.0 / 60.0)
		await get_tree().process_frame


func _run() -> void:
	var arena: Node2D = load("res://scenes/arena.tscn").instantiate()
	add_child(arena)
	fighter = arena.get_node("Fighter")
	# 禁用自动推进，测试按物理帧驱动正式运动模块，保留真实物理碰撞。
	fighter.set_physics_process(false)
	fighter.fighter_input.set_physics_process(false)
	fighter.state_machine.set_physics_process(false)
	fighter.advancer.set_physics_process(false)
	var left_wall: StaticBody2D = arena.get_node("StaticBody2D")
	var right_wall: StaticBody2D = arena.get_node("StaticBody2D3")
	var authored_size: Vector2 = fighter.body_shape.shape.size
	var authored_position := fighter.body_shape.position
	var variants := [
		{size = authored_size, offset = authored_position.x, left = 0.0, right = 1280.0},
		{size = Vector2(60, authored_size.y), offset = -9.0, left = 0.0, right = 1280.0},
		{size = Vector2(160, authored_size.y), offset = 12.0, left = 0.0, right = 1280.0},
		{size = Vector2(60, authored_size.y), offset = -9.0, left = 120.0, right = 1100.0},
	]
	for variant in variants:
		left_wall.position.x = variant.left
		right_wall.position.x = variant.right
		fighter.body_shape.shape.size = variant.size
		fighter.body_shape.position = Vector2(variant.offset, authored_position.y)
		var body_position := fighter.body_shape.position
		var body_size: Vector2 = fighter.body_shape.shape.size
		var root := fighter.state_machine.get_root()
		root.goto(&"crouch")
		var crouch_definition := (root.get_state(&"crouch") as FighterState).state_definition.hit_state_definition
		check(fighter._current_hit_state == fighter.hit_states[crouch_definition], "crouch still selects its combat pose")
		check(fighter.body_shape.shape.size == body_size and fighter.body_shape.position == body_position, "crouching preserves edited world shape")
		root.goto(&"idle")
		check(fighter.body_shape.shape.size == body_size and fighter.body_shape.position == body_position, "standing up does not restore cached world geometry")
		for side in [-1, 1]:
			var wall_x: float = variant.left if side < 0 else variant.right
			var edge_offset: float = body_position.x + side * body_size.x * 0.5
			fighter.position = Vector2(wall_x - edge_offset - side * 8.0, 640.0)
			fighter._movement.reset()
			await step(float(side), 12)
			var gap: float = wall_x - (fighter.global_position.x + edge_offset)
			check(absf(gap) < 0.2, "edited body edge reaches actual wall: width=%s offset=%s wall=%s gap=%s" % [body_size.x, body_position.x, wall_x, gap])
			check(fighter.is_on_wall() and fighter.get_wall_normal().x * side < -0.9, "physics reports the contacted wall and its normal")
			check(is_zero_approx(fighter.velocity.x), "move_and_slide stops velocity into wall")
			check(fighter.is_on_floor(), "wall contact preserves floor contact")
			var wall_position := fighter.global_position.x
			await step(float(-side), 4)
			check((fighter.global_position.x - wall_position) * -side > 0.5, "fighter can immediately walk away from wall")
			check(not fighter.is_on_wall(), "wall contact clears after moving away")
	arena.queue_free()
	await get_tree().process_frame
	print("MAP COLLISION TESTS: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
