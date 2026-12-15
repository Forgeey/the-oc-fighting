class_name GuiHexagonGrid
extends Control

## 六边形六方连续网格：尖顶六边形横向错位半格铺满，相邻六边形共用边，线条比背景略浅。

const RADIUS: float = 40.0
const HALF_WIDTH: float = 34.641016
const ROW_PITCH: float = 60.0
const COLUMN_PITCH: float = 69.282032
const LINE_WIDTH: float = 2.0
const LINE_COLOR: Color = Color(0.149, 0.149, 0.165, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var origin := size * 0.5
	var rows := int(ceil(size.y / ROW_PITCH)) + 2
	var columns := int(ceil(size.x / COLUMN_PITCH)) + 2
	for row: int in range(-rows, rows + 1):
		var center_y := origin.y + row * ROW_PITCH
		if center_y + RADIUS < 0.0 or center_y - RADIUS > size.y:
			continue
		var row_offset := HALF_WIDTH if (row & 1) != 0 else 0.0
		for column: int in range(-columns, columns + 1):
			var center := Vector2(origin.x + row_offset + column * COLUMN_PITCH, center_y)
			if center.x + HALF_WIDTH < 0.0 or center.x - HALF_WIDTH > size.x:
				continue
			var points := PackedVector2Array([
				center + Vector2(0.0, -RADIUS),
				center + Vector2(HALF_WIDTH, -RADIUS * 0.5),
				center + Vector2(HALF_WIDTH, RADIUS * 0.5),
				center + Vector2(0.0, RADIUS),
				center + Vector2(-HALF_WIDTH, RADIUS * 0.5),
				center + Vector2(-HALF_WIDTH, -RADIUS * 0.5),
				center + Vector2(0.0, -RADIUS),
			])
			draw_polyline(points, LINE_COLOR, LINE_WIDTH, false)
