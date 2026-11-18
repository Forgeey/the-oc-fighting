extends SceneTree
const PlaneMath = preload("res://scripts/plane_projection.gd")
const ProjectedPlane = preload("res://scripts/projective_plane.gd")
var failures: Array[String] = []
var map: Node
var checks := 0
var max_error := 0.0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	map = load("res://scenes/city_map.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	await process_frame
	map.set_process(false)
	map.get_node("UI").visible = false
	check(map.load_error.is_empty(), "Scene loads")
	check(map.entries.size() == 29, "29 shared exported artwork layers")
	var meshes := 0
	var cards := 0
	for layer_name in map.entries:
		var entry: Dictionary = map.entries[layer_name]
		if entry.mesh:
			meshes += 1
			check(entry.node is MeshInstance2D, "Actual mesh, not ColorRect: " + layer_name)
			check(entry.node.triangle_count >= 2, "Triangulated plane: " + layer_name)
		else:
			cards += 1
			check(entry.node is Parallax2D, "Actual built-in Parallax2D: " + layer_name)
		var source: Vector2 = entry.bounds.get_center()
		var expected := (source - Vector2(480, 300)) * 2.0
		var actual: Vector2
		if entry.mesh:
			actual = PlaneMath.map_source(source, entry.node.projection_matrix)
		else:
			actual = entry.node.art_sprite.to_global(source - entry.bounds.position)
		var error := actual.distance_to(expected)
		max_error = maxf(max_error, error)
		check(error < 0.02, "Reference alignment: " + layer_name)
	check(meshes == 16 and cards == 13, "16 local plane meshes and 13 paper/parallax cards")
	check(map.entries.left_tower_side.node is MeshInstance2D, "Building side never uses Parallax2D")
	check(map.entries.ground_in_front_of_players.node.get_index() > map.entries.player_left_reference.node.get_index(), "Front ground order preserved")
	await _capture("reference")
	map.flat_comparison = true
	map.update_projection()
	await _capture("flat_reference")
	map.flat_comparison = false
	map.set_sampling_mode(1)
	var cases := [["left", -700, 210], ["right", 700, 210], ["low", 0, 80], ["high", 0, 420],
		["left_low", -700, 80], ["right_low", 700, 80], ["left_high", -700, 420], ["right_high", 700, 420]]
	for sample in cases:
		map.camera.ground_position.x = sample[1]
		map.camera.height = sample[2]
		map.update_projection()
		var eye: Vector3 = map.camera.render_eye
		var world := Vector3.ZERO
		var screen: Vector2 = PlaneMath.project(world, eye, Vector2(1280,720), map.camera.focal_length, map.camera.horizon)
		var a: Vector2 = PlaneMath.map_source(Vector2(800,600), map.entries.ground_behind_players.node.projection_matrix)
		var b: Vector2 = PlaneMath.map_source(Vector2(800,600), map.entries.ground_in_front_of_players.node.projection_matrix)
		check(a.distance_to(b) < 0.01 and a.distance_to(screen) < 0.01, "Ground shared boundary: " + sample[0])
		await _capture(sample[0])
	# Validate finite source coverage across zoom, height, lateral limits and sampling.
	for mode in [0, 1, 2]:
		map.set_sampling_mode(mode)
		for zoom in [0.75, 1.0, 1.5, 2.0, 3.0]:
			for requested_x in [-700.0, 700.0]:
				for requested_height in [80.0, 210.0, 420.0]:
					map.camera.art_scale = zoom
					map.camera.ground_position.x = requested_x
					map.camera.height = requested_height
					map.update_projection()
					var eye: Vector3 = map.camera.render_eye
					var half_width := minf(640.0, 800.0 * zoom)
					for screen_x in [640.0 - half_width + 0.5, 640.0 + half_width - 0.5]:
						var ray := Vector3((screen_x - 640.0) / map.camera.focal_length,
							(map.camera.horizon - 719.5) / map.camera.focal_length, 1.0)
						var hit := eye + ray * (-eye.y / ray.y)
						var source: Vector2 = PlaneMath.world_to_source(hit)
						check(source.is_finite() and source.x >= 0 and source.x < 1600 and source.y > 530 and source.y < 960,
							"Finite ground footprint for sampling/zoom/height/pan")
	map.set_sampling_mode(1)
	map.camera.reset_view()
	map.update_projection()
	# Generic normals: a slanted vertical wall, an inclined surface, and axis planes.
	for definition in [[Vector3(0.8,0,-0.6), Vector3(420,0,-100)],
		[Vector3(0.2,0.9,0.3).normalized(), Vector3(100,0,300)],
		[Vector3.UP, Vector3.ZERO], [Vector3.BACK, Vector3(0,0,900)], [Vector3.RIGHT, Vector3(-800,0,0)]]:
		var normal: Vector3 = definition[0]
		var point: Vector3 = definition[1]
		var center := point + Vector3(0,120,200)
		center -= normal * normal.dot(center - point)
		var tangent := normal.cross(Vector3.UP).normalized()
		if tangent.length_squared() < 0.01:
			tangent = Vector3.RIGHT
		for u in [-90.0, 0.0, 90.0]:
			var world: Vector3 = center + tangent * u
			var source: Vector2 = PlaneMath.world_to_source(world)
			check(PlaneMath.source_to_world(source, normal, point).distance_to(world) < 0.02, "Arbitrary plane reference inverse")
			for eye in [Vector3(-300,150,-1400), Vector3(250,300,-1150), Vector3(50,190,-1650)]:
				var matrix: Basis = PlaneMath.screen_matrix(normal, point, eye, Vector2(1280,720), 933.333333, 460)
				var actual: Vector2 = PlaneMath.map_source(source, matrix)
				var expected: Vector2 = PlaneMath.project(world, eye, Vector2(1280,720), 933.333333, 460)
				var error := actual.distance_to(expected)
				max_error = maxf(max_error, error)
				check(error < 0.03, "Arbitrary plane homography matches world projection")
	# Verify perspective UV interpolation even with changed camera Z (non-affine H).
	_test_projective_uv()
	var normal: Vector3 = map.tilted_data.normal
	check(absf(normal.y) < 0.00001 and absf(normal.x) > 0.1 and absf(normal.z) > 0.1, "Demo is vertical but oblique to camera")
	for world in map.tilted_data.world_corners:
		check(absf(normal.dot(world - map.tilted_data.point)) < 0.001, "Tilted wall is coplanar")
	map.camera.reset_view()
	map.tilted_wall_visible = true
	map.update_projection()
	await _capture("slanted_reference")
	map.camera.ground_position.x = 300
	map.update_projection()
	await _capture("slanted_moved")
	map.set_sampling_mode(2)
	check(map.entries.left_tower_side.node.texture.get_image().has_mipmaps(), "Opt-in mipmap texture exists")
	map.update_projection()
	await _capture("slanted_filtered")
	map.tilted_wall_visible = false
	map.camera.reset_view()
	map.camera.overview(Vector2(1280,720))
	map.set_sampling_mode(1)
	map.update_projection()
	await _capture("overview")
	map.flat_comparison = true
	map.update_projection()
	await _capture("flat_overview")
	map.flat_comparison = false
	map.camera.reset_view()
	map.show_players = false
	map.update_projection()
	check(not map.entries.player_left_reference.node.visible and not map.entries.player_right_faces_left.node.visible, "Exactly two optional player references")
	await _capture("map_only")
	map.show_players = true
	# Slow motion sweeps are test artifacts, not a claim that changing mesh cures aliasing.
	for mode in [0,1,2]:
		map.set_sampling_mode(mode)
		var previous_eye := Vector3.INF
		var held_frames := 0
		for frame in 24:
			map.camera.ground_position.x = -6.0 + frame * 0.5
			map.update_projection()
			if map.camera.render_eye == previous_eye:
				held_frames += 1
			previous_eye = map.camera.render_eye
			await _capture("sweep_%d/frame_%03d" % [mode,frame])
		check(held_frames > 12 if mode == 0 else held_frames == 0, "Shared snap holds vs continuous motion")
	# Near-plane crossing generates a clipped polygon, without negative W/infinite vertices.
	var plane = map.tilted_wall
	plane.update_projection(Vector3(500,210,100), Vector2(1280,720), 933.333333, 460)
	check(plane.has_near_clip, "General plane near clipping is exercised")
	for source in plane.active_source_polygon:
		check(PlaneMath.map_source(source, plane.projection_matrix).is_finite(), "Near-clipped vertex is finite")
	map.set_sampling_mode(0)
	map.camera.reset_view()
	map.update_projection()
	map.get_node("UI").visible = true
	await _capture("with_ui")
	print("CITY_MAP_TESTS: checks=%d meshes=16 cards=13 max_error=%.6f failures=%d" % [checks,max_error,failures.size()])
	map.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _test_projective_uv() -> void:
	var normal: Vector3 = map.tilted_data.normal
	var point: Vector3 = map.tilted_data.point
	var matrix: Basis = PlaneMath.screen_matrix(normal, point, Vector3(200,240,-1000), Vector2(1280,720), 933.333333,460)
	var source: PackedVector2Array = map.tilted_data.polygon
	for triangle in [[0,1,2],[0,2,3]]:
		var qs: Array[Vector3] = []
		var projected := PackedVector2Array()
		for index in triangle:
			var normalized: Vector2 = (source[index] - PlaneMath.PRINCIPAL) / PlaneMath.REFERENCE_FOCAL
			var p: Vector3 = matrix * Vector3(normalized.x, normalized.y, 1)
			qs.append(Vector3(source[index].x, source[index].y, 1) / p.z)
			projected.append(Vector2(p.x,p.y)/p.z)
		var weights := Vector3(0.23,0.31,0.46)
		var q: Vector3 = qs[0]*weights.x+qs[1]*weights.y+qs[2]*weights.z
		var interpolated_source := Vector2(q.x,q.y)/q.z
		var current_pixel := projected[0]*weights.x+projected[1]*weights.y+projected[2]*weights.z
		check(PlaneMath.map_source(interpolated_source, matrix).distance_to(current_pixel)<0.03,"Projective UV interpolation is continuous across both triangles")

func _capture(label: String) -> void:
	var directory := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			directory = arg.trim_prefix("--capture-dir=")
	if directory.is_empty():
		return
	var file := directory.path_join(label + ".png")
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(not image.is_empty(), "Capture " + label)
	if not image.is_empty():
		check(image.save_png(file)==OK, "Save " + label)
