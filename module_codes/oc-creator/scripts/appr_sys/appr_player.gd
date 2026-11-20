class_name FighterApprPlayer
extends Node2D
## 角色预览节点
## 一个时钟驱动整名角色；切换部件只更新该槽位，不重置播放进度。

## 调用方指定动作；当前预览只使用idle，不写入角色配方。
@export var action_id: StringName = &"000001"

const COLOR_MAP = preload("res://scripts/appr_sys/appr_color_map.gd")

var recipe: FighterApprRecipe
var anim_library: FighterApprAnimLibrary
var part_library: FighterApprPartLibrary
## 角色实际显示的Sprite2D节点；换装时替换，卸装时释放。
var part_sprites: Dictionary = {}
## 当前使用的AnimDefinition引用；播放时读取帧数和逐帧Z，不复制图片。
var _part_anims: Dictionary = {}
var frame_tick: int = 0
var _frame_progress: float = 0.0


## 绑定配方和动画库，按已选部件建立角色；所有部件共用当前播放进度。
func setup(appr_recipe: FighterApprRecipe, library: FighterApprAnimLibrary, parts: FighterApprPartLibrary) -> void:
	recipe = appr_recipe
	anim_library = library
	part_library = parts
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for slot_id: String in recipe.selected_appr_part_ids:
		refresh_part(StringName(slot_id))


## 替换或移除一个槽位的精灵，新部件立即接续当前帧，不重置整名角色。
func refresh_part(slot_id: StringName) -> void:
	if part_sprites.has(slot_id):
		part_sprites[slot_id].free()
		part_sprites.erase(slot_id)
		_part_anims.erase(slot_id)
	var part_id: Variant = recipe.selected_appr_part_ids[String(slot_id)]
	if part_id == null:
		return
	var anim := anim_library.get_anim(StringName(part_id), action_id)
	var sprite := Sprite2D.new()
	sprite.name = "Slot" + String(slot_id)
	sprite.texture = anim.texture
	sprite.centered = false
	sprite.hframes = anim.frame_count
	add_child(sprite)
	part_sprites[slot_id] = sprite
	_part_anims[slot_id] = anim
	refresh_colors(slot_id)
	_apply_frame(slot_id)


## 将配方配色上传到该槽位的独立材质，只在换装或改色时调用。
func refresh_colors(slot_id: StringName) -> void:
	COLOR_MAP.apply(part_sprites[slot_id], get_part_colors(slot_id))


## 返回实际显示的配色，包含未单独设置部位的身体主色继承，不写入重复配色。
func get_part_colors(slot_id: StringName) -> Dictionary:
	return COLOR_MAP.resolve(recipe, part_library, slot_id)


## 身体主色变化时，只更新仍在继承的已装备部位，不覆盖独立颜色。
func refresh_body_colors() -> void:
	for slot_id: StringName in part_sprites:
		var part := part_library.get_part(StringName(recipe.selected_appr_part_ids[String(slot_id)]))
		if COLOR_MAP.follows_body(recipe, part):
			refresh_colors(slot_id)


## 将经过的秒数换算成统一素材帧进度，再同步全部部件的画面和层次。
func advance(delta: float) -> void:
	_frame_progress += delta * FighterApprAnimDefinition.PLAYBACK_FPS
	var steps := int(_frame_progress)
	_frame_progress -= steps
	frame_tick += steps
	for slot_id: StringName in part_sprites:
		_apply_frame(slot_id)


## 每个渲染帧调用统一播放推进，不为各部件单独计时。
func _process(delta: float) -> void:
	advance(delta)


## 按当前进度循环取出该部件的动画帧，同时应用这一帧的Z值。
func _apply_frame(slot_id: StringName) -> void:
	var anim: FighterApprAnimDefinition = _part_anims[slot_id]
	var sprite: Sprite2D = part_sprites[slot_id]
	sprite.frame = frame_tick % anim.frame_count
	sprite.z_index = anim.frame_z_indices[sprite.frame]
