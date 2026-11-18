extends Node
## Shared observation camera for local projective meshes and parallax cards.
@export var ground_position := Vector2(0.0, -1400.0)
@export var height := 210.0
@export var speed := 320.0
@export_range(0.75, 3.0, 0.05) var art_scale := 2.0
@export var horizontal_limits := Vector2(-700, 700)
@export var height_limits := Vector2(80, 420)
var focal_length := 933.333333
var horizon := 460.0
var effective_horizontal_limit := 700.0
var effective_min_height := 80.0
var render_eye := Vector3(0, 210, -1400)
var snap_camera := true

func move(delta: float) -> void:
	var direction := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))).normalized()
	ground_position.x += direction.x * speed * delta
	height += direction.y * speed * delta
	if Input.is_physical_key_pressed(KEY_R):
		reset_view()

func configure_projection(screen: Vector2) -> void:
	focal_length = (1400.0 / 3.0) * art_scale
	horizon = screen.y * 0.5 + 50.0 * art_scale
	var below := maxf(screen.y - horizon, 1.0)
	effective_min_height = maxf(height_limits.x, 210.0 * below / (art_scale * 430.0))
	height = clampf(height, effective_min_height, height_limits.y)
	var half_width := minf(screen.x / (2.0 * art_scale), 800.0)
	var footprint_limit := maxf(800.0 - half_width, 0.0) * art_scale * height / below
	effective_horizontal_limit = minf(minf(absf(horizontal_limits.x), horizontal_limits.y), footprint_limit)
	ground_position.x = clampf(ground_position.x, -effective_horizontal_limit, effective_horizontal_limit)
	render_eye = Vector3(ground_position.x, height, ground_position.y)
	if snap_camera:
		# One shared source-pixel grid at battle Z=0. Never round adjacent vertices separately.
		var step := 3.0
		render_eye.x = snappedf(render_eye.x, step)
		render_eye.y = 210.0 + snappedf(render_eye.y - 210.0, step)
		# Snap inward at finite coverage limits, preserving the ground footprint guarantee.
		var snapped_min := ceilf(effective_min_height / step) * step
		render_eye.y = maxf(render_eye.y, snapped_min)
		var safe_limit := minf(effective_horizontal_limit, maxf(800.0 - half_width, 0.0) * art_scale * render_eye.y / below)
		var grid_limit := floorf(safe_limit / step) * step
		render_eye.x = clampf(render_eye.x, -grid_limit, grid_limit)

func reset_view() -> void:
	ground_position = Vector2(0, -1400)
	height = 210.0
	art_scale = 2.0

func overview(screen: Vector2) -> void:
	reset_view()
	art_scale = minf(screen.x / 1600.0, screen.y / 960.0)
