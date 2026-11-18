extends Parallax2D
## Only upright paper/background layers use this. Never building sides or ground.
var art_sprite: Sprite2D
var world_depth := 0.0

func configure(art: Texture2D, bounds: Rect2, depth: float) -> void:
	world_depth = depth
	ignore_camera_scroll = true
	follow_viewport = false
	repeat_size = Vector2.ZERO
	# Built-in Parallax2D displacement agrees with the chosen fixed-Z projection.
	scroll_scale = Vector2.ONE * 1400.0 / (depth + 1400.0)
	art_sprite = Sprite2D.new()
	art_sprite.name = "CroppedArtwork"
	art_sprite.texture = art
	art_sprite.centered = false
	art_sprite.region_enabled = true
	art_sprite.region_rect = bounds
	art_sprite.region_filter_clip_enabled = true
	art_sprite.position = bounds.position
	add_child(art_sprite)

func update_projection(eye: Vector3, screen: Vector2, art_scale: float, focal: float, horizon: float) -> void:
	art_sprite.scale = Vector2.ONE * art_scale
	# Child position is also source pixels, transformed by the same scale.
	art_sprite.position = art_sprite.region_rect.position * art_scale
	scroll_offset = Vector2(screen.x * 0.5 - 800.0 * art_scale, horizon - 530.0 * art_scale)
	screen_offset = Vector2(eye.x, 210.0 - eye.y) * focal / 1400.0

func set_sampling(art: Texture2D, filtered: bool) -> void:
	art_sprite.texture = art
	art_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if filtered else CanvasItem.TEXTURE_FILTER_NEAREST
