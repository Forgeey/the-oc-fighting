extends MeshInstance2D
## Reusable arbitrary-orientation plane, not a special-case building side.
const PlaneMath = preload("res://scripts/plane_projection.gd")
const MESH_SHADER = preload("res://shaders/projective_mesh.gdshader")
@export var plane_normal := Vector3.BACK
@export var plane_point := Vector3.ZERO
@export var reference_polygon := PackedVector2Array()
@export var canvas_size := Vector2(1600, 960)
var world_polygon := PackedVector3Array()
var active_source_polygon := PackedVector2Array()
var projection_matrix := Basis.IDENTITY
var last_error := ""
var triangle_count := 0
var has_near_clip := false
var _shader_material: ShaderMaterial

func configure(art: Texture2D, polygon: PackedVector2Array, normal: Vector3, point: Vector3) -> bool:
	if normal.length_squared() < 0.000001 or polygon.size() < 3:
		last_error = "ProjectedPlane requires a nonzero normal and a nondegenerate source polygon."
		return false
	plane_normal = normal.normalized()
	plane_point = point
	texture = art
	canvas_size = art.get_size()
	reference_polygon = PlaneMath.clip_reference_polygon(polygon, plane_normal, plane_point)
	if reference_polygon.size() < 3 or Geometry2D.triangulate_polygon(reference_polygon).is_empty():
		last_error = "Reference polygon is degenerate or the plane passes through the reference camera."
		return false
	world_polygon.clear()
	for source in reference_polygon:
		var world: Vector3 = PlaneMath.source_to_world(source, plane_normal, plane_point)
		if not world.is_finite():
			last_error = "Reference plane has an invalid camera intersection."
			return false
		world_polygon.append(world)
	_shader_material = ShaderMaterial.new()
	_shader_material.shader = MESH_SHADER
	material = _shader_material
	set_sampling(art, false)
	_build_mesh(reference_polygon)
	return true

func set_sampling(art: Texture2D, filtered: bool) -> void:
	texture = art
	_shader_material.set_shader_parameter("art_nearest", art)
	_shader_material.set_shader_parameter("art_filtered", art)
	_shader_material.set_shader_parameter("filtered", filtered)

func _build_mesh(polygon: PackedVector2Array) -> void:
	active_source_polygon = polygon
	if polygon.size() < 3:
		mesh = null
		triangle_count = 0
		return
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	for source in polygon:
		vertices.append((source - PlaneMath.PRINCIPAL) / PlaneMath.REFERENCE_FOCAL)
		uv.append(source / canvas_size)
	var indices := Geometry2D.triangulate_polygon(polygon)
	triangle_count = indices.size() / 3
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = result

func update_projection(eye: Vector3, screen: Vector2, focal: float, horizon: float) -> void:
	var clipped: PackedVector3Array = PlaneMath.clip_near_plane(world_polygon, eye.z + 1.0)
	has_near_clip = clipped != world_polygon
	var source := PackedVector2Array()
	for world in clipped:
		source.append(PlaneMath.world_to_source(world))
	if not has_near_clip:
		source = reference_polygon
	if source != active_source_polygon:
		_build_mesh(source)
	if clipped.size() < 3:
		visible = false
		return
	projection_matrix = PlaneMath.screen_matrix(plane_normal, plane_point, eye, screen, focal, horizon)
	# Keep reciprocal weights comfortably scaled, including planes with negative k.
	var center := Vector2.ZERO
	for vertex in source:
		center += vertex
	center /= source.size()
	var normalized := (center - PlaneMath.PRINCIPAL) / PlaneMath.REFERENCE_FOCAL
	var denominator := (projection_matrix * Vector3(normalized.x, normalized.y, 1)).z
	if absf(denominator) < 0.0000001:
		visible = false
		return
	projection_matrix = Basis(projection_matrix.x / denominator,
		projection_matrix.y / denominator, projection_matrix.z / denominator)
	_shader_material.set_shader_parameter("reference_to_screen", projection_matrix)
	# Shader-deformed geometry needs its projected culling bounds, not normalized input bounds.
	var bounds := Rect2(PlaneMath.project(clipped[0], eye, screen, focal, horizon), Vector2.ZERO)
	for world in clipped:
		bounds = bounds.expand(PlaneMath.project(world, eye, screen, focal, horizon))
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, bounds.grow(2.0))
	visible = bounds.grow(2.0).intersects(Rect2(Vector2.ZERO, screen))
