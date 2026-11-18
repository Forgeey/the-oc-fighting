extends Node2D
const PlaneMath = preload("res://scripts/plane_projection.gd")
const ProjectedPlane = preload("res://scripts/projective_plane.gd")
const Card = preload("res://scripts/parallax_card.gd")
const TextureBank = preload("res://scripts/texture_bank.gd")
const SlantedSample = preload("res://scripts/slanted_wall_sample.gd")
const MANIFEST_PATH := "res://sprites/city_map/manifest.json"
const LAYER_DIRECTORY := "res://sprites/city_map/"
@export var tilted_wall_visible := false
@export var start_at_slanted_wall := false
@onready var camera = $MapCamera
@onready var surfaces: Node2D = $Surfaces
@onready var status: Label = $UI/Panel/Rows/Status
@onready var mode_label: Label = $UI/Panel/Rows/Mode
var manifest: Dictionary = {}
var entries: Dictionary = {}
var load_error := ""
var show_players := true
var show_guides := false
var flat_comparison := false
# 0 = shared snapped camera + nearest; 1 = smooth + nearest; 2 = smooth + mipmaps.
var sampling_mode := 0
var textures = TextureBank.new()
var tilted_wall
var tilted_data: Dictionary = {}
var flat_sprite: Sprite2D
var guide: Line2D

func _ready() -> void:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(MANIFEST_PATH)) != OK or not json.data is Dictionary:
		_fail("Cannot read the calibrated city manifest.")
		return
	manifest = json.data
	if manifest.get("assets", []).size() != 30 or manifest.get("buildings", []).size() != 6:
		_fail("This experiment requires the explicitly calibrated city map.")
		return
	_create_surfaces()
	if not load_error.is_empty():
		return
	_create_helpers()
	if start_at_slanted_wall:
		camera.ground_position.x = 300.0
	set_sampling_mode(sampling_mode)
	update_projection()

func _fail(message: String) -> void:
	load_error = message
	push_error(message)
	status.text = message
	status.modulate = Color.ORANGE_RED

func _create_surfaces() -> void:
	var buildings: Dictionary = {}
	for building in manifest.buildings:
		buildings[building.id] = building
	for asset in manifest.assets:
		var layer_name: String = asset.name
		if layer_name == "REF_perspective":
			continue
		var path := LAYER_DIRECTORY + layer_name + ".png"
		if entries.has(layer_name) or not ResourceLoader.exists(path):
			_fail("Duplicate or missing layer: " + layer_name)
			return
		var art: Texture2D = textures.get_art(path, false)
		var a: Array = asset.content_bounds
		var bounds := Rect2(a[0], a[1], a[2], a[3])
		var is_ground: bool = asset.face_type == "ground" or layer_name in ["foreground_details", "player_contact_shadows"]
		var is_building: bool = buildings.has(asset.object_id)
		var node
		var normal := Vector3.BACK
		var point := Vector3.ZERO
		if is_ground or is_building:
			if is_ground:
				normal = Vector3.UP
			elif layer_name.ends_with("_side"):
				var building: Dictionary = buildings[asset.object_id]
				var edge: Array = building.side[0]
				var foot_y: float = building.side[3][1]
				normal = Vector3.RIGHT
				point.x = (float(edge[0]) - 800.0) * 210.0 / (foot_y - 530.0)
			else:
				point.z = float(buildings[asset.object_id].world_proposal.ground_position[2])
			node = ProjectedPlane.new()
			node.name = layer_name
			if not node.configure(art, PlaneMath.rectangle_polygon(bounds), normal, point):
				_fail(layer_name + ": " + node.last_error)
				node.free()
				return
		else:
			node = Card.new()
			node.name = layer_name
			node.configure(art, bounds, float(manifest.runtime_paper_depths.get(layer_name, 0.0)))
		surfaces.add_child(node)
		entries[layer_name] = {"node": node, "path": path, "mesh": is_ground or is_building,
			"normal": normal, "point": point, "bounds": bounds}

func _create_helpers() -> void:
	tilted_data = SlantedSample.create()
	tilted_wall = ProjectedPlane.new()
	tilted_wall.name = "SlantedVerticalWallCalibration"
	if not tilted_wall.configure(tilted_data.texture, tilted_data.polygon, tilted_data.normal, tilted_data.point):
		_fail(tilted_wall.last_error)
	add_child(tilted_wall)
	guide = Line2D.new()
	guide.default_color = Color(0.4, 1, 0.9, 0.75)
	guide.width = 1.0
	add_child(guide)
	flat_sprite = Sprite2D.new()
	flat_sprite.name = "ReferenceOnlyNotRuntimeMap"
	flat_sprite.texture = load("res://sprites/地图.预览.png")
	flat_sprite.centered = false
	flat_sprite.visible = false
	add_child(flat_sprite)

func set_sampling_mode(value: int) -> void:
	sampling_mode = posmod(value, 3)
	camera.snap_camera = sampling_mode == 0
	for entry in entries.values():
		entry.node.set_sampling(textures.get_art(entry.path, sampling_mode == 2), sampling_mode == 2)
	if is_instance_valid(tilted_wall):
		# The generated diagnostic grid is separate from the map PNGs.
		var art: Texture2D = tilted_data.texture
		if sampling_mode == 2:
			if not tilted_data.has("filtered_texture"):
				var image: Image = art.get_image()
				image.generate_mipmaps()
				tilted_data.filtered_texture = ImageTexture.create_from_image(image)
			art = tilted_data.filtered_texture
		tilted_wall.set_sampling(art, sampling_mode == 2)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F: camera.overview(get_viewport_rect().size)
		KEY_TAB: flat_comparison = not flat_comparison
		KEY_G: show_guides = not show_guides
		KEY_P: show_players = not show_players
		KEY_U: $UI.visible = not $UI.visible
		KEY_T: tilted_wall_visible = not tilted_wall_visible
		KEY_V: set_sampling_mode(sampling_mode + 1)
		KEY_EQUAL, KEY_KP_ADD: camera.art_scale = clampf(camera.art_scale + 0.1, 0.75, 3.0)
		KEY_MINUS, KEY_KP_SUBTRACT: camera.art_scale = clampf(camera.art_scale - 0.1, 0.75, 3.0)

func _process(delta: float) -> void:
	if not load_error.is_empty():
		return
	camera.move(delta)
	update_projection()

func update_projection() -> void:
	if not load_error.is_empty():
		return
	var screen := get_viewport_rect().size
	camera.configure_projection(screen)
	var mesh_count := 0
	var triangles := 0
	for layer_name in entries:
		var entry: Dictionary = entries[layer_name]
		var node: Node2D = entry.node
		if entry.mesh:
			node.update_projection(camera.render_eye, screen, camera.focal_length, camera.horizon)
			mesh_count += 1
			triangles += node.triangle_count
		else:
			node.update_projection(camera.render_eye, screen, camera.art_scale, camera.focal_length, camera.horizon)
			node.visible = true
		if layer_name.begins_with("player_") and not show_players:
			node.visible = false
	surfaces.visible = not flat_comparison
	tilted_wall.update_projection(camera.render_eye, screen, camera.focal_length, camera.horizon)
	tilted_wall.visible = tilted_wall.visible and tilted_wall_visible and not flat_comparison
	flat_sprite.visible = flat_comparison
	flat_sprite.scale = Vector2.ONE * camera.art_scale
	flat_sprite.position = Vector2(screen.x * 0.5 - 800.0 * camera.art_scale, camera.horizon - 530.0 * camera.art_scale)
	guide.visible = show_guides and not flat_comparison
	guide.points = PackedVector2Array([
		PlaneMath.project(Vector3(-2200, 0, 0), camera.render_eye, screen, camera.focal_length, camera.horizon),
		PlaneMath.project(Vector3(2200, 0, 0), camera.render_eye, screen, camera.focal_length, camera.horizon)])
	var modes := ["共享像素网格 / 最近邻", "连续相机 / 最近邻", "连续相机 / 过滤+mipmap"]
	mode_label.text = "城市地图 · " + ("原图对照" if flat_comparison else modes[sampling_mode])
	status.text = "X %.0f→%.0f  高度 %.0f→%.0f  %.2fx  %d 网格/%d 三角形＋%d 视差层  斜墙 %s" % [
		camera.ground_position.x, camera.render_eye.x, camera.height, camera.render_eye.y, camera.art_scale,
		mesh_count, triangles, entries.size() - mesh_count, "开" if tilted_wall_visible else "关"]
