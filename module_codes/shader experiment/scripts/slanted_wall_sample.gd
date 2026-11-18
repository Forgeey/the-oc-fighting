extends RefCounted
## A generated calibration grid, NOT final map artwork. Its source is already
## preprojected from a vertical wall rotated around Y, to test a non-axis plane.
const PlaneMath = preload("res://scripts/plane_projection.gd")

static func create() -> Dictionary:
	var bottom_a := Vector3(420, 0, -100)
	var bottom_b := Vector3(900, 0, 500)
	var up := Vector3(0, 380, 0)
	var axis := bottom_b - bottom_a
	var normal := axis.cross(up).normalized()
	var polygon := PackedVector2Array()
	for world in [bottom_a + up, bottom_b + up, bottom_b, bottom_a]:
		polygon.append(PlaneMath.world_to_source(world))
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	for vertex in polygon:
		bounds = bounds.expand(vertex)
	var image := Image.create(1600, 960, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for y in range(int(floorf(bounds.position.y)), int(ceilf(bounds.end.y))):
		for x in range(int(floorf(bounds.position.x)), int(ceilf(bounds.end.x))):
			var world: Vector3 = PlaneMath.source_to_world(Vector2(x + 0.5, y + 0.5), normal, bottom_a)
			if not world.is_finite():
				continue
			var u := (world - bottom_a).dot(axis) / axis.length_squared()
			var v := world.y / up.y
			if u < 0 or u > 1 or v < 0 or v > 1:
				continue
			var color := Color("31556d") if (int(u * 8) + int(v * 6)) % 2 == 0 else Color("9abfc5")
			if u < 0.015 or u > 0.985 or v < 0.015 or v > 0.985:
				color = Color("ffd081")
			elif fposmod(u * 8, 1.0) < 0.035 or fposmod(v * 6, 1.0) < 0.035:
				color = Color("e9f2df")
			image.set_pixel(x, y, color)
	return {"texture": ImageTexture.create_from_image(image), "polygon": polygon,
		"normal": normal, "point": bottom_a, "world_corners": [bottom_a + up, bottom_b + up, bottom_b, bottom_a]}
