extends RefCounted
## General plane n.dot(world - point) = 0. No front/side orientation switch.
const REFERENCE_CAMERA := Vector3(0.0, 210.0, -1400.0)
const PRINCIPAL := Vector2(800.0, 530.0)
const REFERENCE_FOCAL := 1400.0 / 3.0

static func reference_ray(source: Vector2) -> Vector3:
	return Vector3((source.x - PRINCIPAL.x) / REFERENCE_FOCAL,
		(PRINCIPAL.y - source.y) / REFERENCE_FOCAL, 1.0)

static func source_to_world(source: Vector2, normal: Vector3, point: Vector3) -> Vector3:
	var ray := reference_ray(source)
	var denominator := normal.dot(ray)
	if absf(denominator) < 0.0000001:
		return Vector3.INF
	var distance_to_plane := normal.dot(point - REFERENCE_CAMERA) / denominator
	if distance_to_plane <= 0.0:
		return Vector3.INF
	return REFERENCE_CAMERA + ray * distance_to_plane

static func world_to_source(world: Vector3) -> Vector2:
	var relative := world - REFERENCE_CAMERA
	return PRINCIPAL + REFERENCE_FOCAL * Vector2(relative.x, -relative.y) / relative.z

static func project(world: Vector3, eye: Vector3, screen: Vector2, focal: float, horizon: float) -> Vector2:
	var relative := world - eye
	return Vector2(screen.x * 0.5, horizon) + focal * Vector2(relative.x, -relative.y) / relative.z

static func screen_matrix(normal: Vector3, point: Vector3, eye: Vector3,
		screen: Vector2, focal: float, horizon: float) -> Basis:
	# For normalized source p=(sx,sy,1), r=(sx,-sy,1).
	# World-eye is proportional to offset*(n.dot(r)) + k*r.
	# Multiplying by the current projection forms one planar homography.
	var offset := REFERENCE_CAMERA - eye
	var k := normal.dot(point - REFERENCE_CAMERA)
	var world_from_ray := Basis(offset * normal.x + Vector3(k, 0, 0),
		offset * normal.y + Vector3(0, k, 0), offset * normal.z + Vector3(0, 0, k))
	var ray_from_source := Basis(Vector3.RIGHT, Vector3.DOWN, Vector3.BACK)
	var output_projection := Basis(Vector3(focal, 0, 0), Vector3(0, -focal, 0),
		Vector3(screen.x * 0.5, horizon, 1))
	return output_projection * world_from_ray * ray_from_source

static func map_source(source: Vector2, matrix: Basis) -> Vector2:
	var normalized := (source - PRINCIPAL) / REFERENCE_FOCAL
	var result := matrix * Vector3(normalized.x, normalized.y, 1)
	return Vector2(result.x, result.y) / result.z

static func rectangle_polygon(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
		rect.end, Vector2(rect.position.x, rect.end.y)])

static func clip_reference_polygon(polygon: PackedVector2Array, normal: Vector3,
		point: Vector3) -> PackedVector2Array:
	# Trim source-plane infinity, NOT an arbitrary visible screen rectangle.
	# This removes <0.01 source pixel at the ground horizon, keeping finite vertices.
	var k := normal.dot(point - REFERENCE_CAMERA)
	if absf(k) < 0.00001:
		return PackedVector2Array()
	var result := PackedVector2Array()
	for i in polygon.size():
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		var da := normal.dot(reference_ray(a)) * signf(k) - 0.00001
		var db := normal.dot(reference_ray(b)) * signf(k) - 0.00001
		if da >= 0.0:
			result.append(a)
		if (da >= 0.0) != (db >= 0.0):
			result.append(a.lerp(b, da / (da - db)))
	return result

static func clip_near_plane(polygon: PackedVector3Array, near_z: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in polygon.size():
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		var da := a.z - near_z
		var db := b.z - near_z
		if da >= 0.0:
			result.append(a)
		if (da >= 0.0) != (db >= 0.0):
			result.append(a.lerp(b, da / (da - db)))
	return result
