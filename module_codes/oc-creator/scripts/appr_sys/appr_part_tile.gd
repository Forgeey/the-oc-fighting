extends Button
## 固定使用部件idle1第0帧绘制选择按钮，不随角色预览动作或播放帧变化。

## idle1当前对应动作000001；不依据idle1／idle2外观预设的文件名选动作。
const THUMBNAIL_ACTION_ID: StringName = &"000001"

var part_id: Variant = null
var thumbnail: AtlasTexture
var empty_choice: bool = false


## 读取该部件idle1的第0帧，取透明边界生成按钮缩略图，不改原图或角色画布。
static func create_thumbnail(id: StringName, library: FighterApprAnimLibrary) -> AtlasTexture:
	var anim := library.get_anim(id, THUMBNAIL_ACTION_ID)
	var frame_size := Vector2i(int(anim.texture.get_width() / anim.frame_count), anim.texture.get_height())
	var bounds := anim.texture.get_image().get_region(Rect2i(Vector2i.ZERO, frame_size)).get_used_rect()
	var result := AtlasTexture.new()
	result.atlas = anim.texture
	result.region = Rect2(bounds)
	return result


## 绘制空选符号或居中的像素缩略图；禁用时淡化显示。
func _draw() -> void:
	# 绘制部件为空的符号作为按钮
	if empty_choice:
		var center := size * 0.5
		var color := Color("69826b") if not button_pressed else Color("516c41")
		draw_arc(center, 13.0, 0.0, TAU, 32, color, 2.0, true)
		draw_line(center + Vector2(-10, 10), center + Vector2(10, -10), color, 2.0, true)
	# 使用缩略图绘制作为按钮
	else:
		var image_size := thumbnail.region.size
		var ratio := (minf(size.x, size.y) - 12.0) / maxf(image_size.x, image_size.y)
		var zoom := floorf(ratio) if ratio >= 1.0 else 1.0 / ceilf(1.0 / ratio)
		var target_size := image_size * zoom
		draw_texture_rect(thumbnail, Rect2((size - target_size).floor() * 0.5, target_size), false, Color(1, 1, 1, 0.35) if disabled else Color.WHITE)
