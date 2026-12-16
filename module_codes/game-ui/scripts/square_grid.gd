class_name GuiSquareGrid
extends Control

## 正方形四方连续网格：等距横竖线居中铺满，线条比背景略浅。

const CELL_SIZE: float = 60.0
const LINE_WIDTH: float = 2.0
const LINE_COLOR: Color = Color(0.149, 0.149, 0.165, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var origin := size * 0.5
	var columns := int(ceil(size.x * 0.5 / CELL_SIZE)) + 2
	var rows := int(ceil(size.y * 0.5 / CELL_SIZE)) + 2
	for column: int in range(-columns, columns + 1):
		var x := origin.x + column * CELL_SIZE
		if x >= 0.0 and x <= size.x:
			draw_line(Vector2(x, 0.0), Vector2(x, size.y), LINE_COLOR, LINE_WIDTH)
	for row: int in range(-rows, rows + 1):
		var y := origin.y + row * CELL_SIZE
		if y >= 0.0 and y <= size.y:
			draw_line(Vector2(0.0, y), Vector2(size.x, y), LINE_COLOR, LINE_WIDTH)
