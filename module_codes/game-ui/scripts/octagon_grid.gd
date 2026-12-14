class_name GuiOctagonGrid
extends Control

## 八边形四方连续网格：相邻八边形共用横竖边，斜边围出小方块，线条比背景略浅。

const PITCH: float = 96.0
const HALF: float = 48.0
const HALF_SIDE: float = 20.0
const LINE_WIDTH: float = 2.0
const LINE_COLOR: Color = Color(0.149, 0.149, 0.165, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var origin := size * 0.5
	var count := int(ceil(maxf(size.x, size.y) / PITCH)) + 1
	for row: int in range(-count, count + 1):
		for column: int in range(-count, count + 1):
			var center := origin + Vector2(column, row) * PITCH
			if center.x + HALF < 0.0 or center.x - HALF > size.x or center.y + HALF < 0.0 or center.y - HALF > size.y:
				continue
			var points := PackedVector2Array([
				center + Vector2(-HALF_SIDE, -HALF),
				center + Vector2(HALF_SIDE, -HALF),
				center + Vector2(HALF, -HALF_SIDE),
				center + Vector2(HALF, HALF_SIDE),
				center + Vector2(HALF_SIDE, HALF),
				center + Vector2(-HALF_SIDE, HALF),
				center + Vector2(-HALF, HALF_SIDE),
				center + Vector2(-HALF, -HALF_SIDE),
				center + Vector2(-HALF_SIDE, -HALF),
			])
			draw_polyline(points, LINE_COLOR, LINE_WIDTH, false)
