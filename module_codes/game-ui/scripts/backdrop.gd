class_name GuiBackdrop
extends Control

const CELL_SIZE: int = 64


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	for y: int in range(0, int(ceil(size.y)), CELL_SIZE):
		for x: int in range(0, int(ceil(size.x)), CELL_SIZE):
			if (x / CELL_SIZE + y / CELL_SIZE) % 2 == 1:
				draw_rect(Rect2(Vector2(x, y), Vector2(CELL_SIZE, CELL_SIZE)), Color.WHITE)
