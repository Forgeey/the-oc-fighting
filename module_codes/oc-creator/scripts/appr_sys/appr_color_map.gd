extends RefCounted
## 将现有源色字典上传为两行小纹理；共用shader，每个精灵独立拥有材质和配色表。

## 这些身体部位的第一个可编辑源色为主色，未单独覆盖时继承躯干主色。
const BODY_COLOR_SLOTS: Array[StringName] = [&"01", &"02", &"03", &"04", &"05", &"06", &"16", &"17"]

const SHADER = preload("res://shaders/appr_color_map.gdshader")


## 作者映射表的首个源色约定为部件主色，其余条目仍是独立花纹颜色。
static func main_source(part: FighterApprPartDefinition) -> String:
	return part.color_mappings.keys()[0]


## 初次装配的配色；身体部位省略主色键表示跟随身体，其余颜色保留默认值。
static func initial_colors(part: FighterApprPartDefinition) -> Dictionary:
	var result := part.color_mappings.duplicate()
	if BODY_COLOR_SLOTS.has(part.slot_id) and not result.is_empty():
		result.erase(main_source(part))
	return result


## 继承只由主色覆盖键是否存在决定，不以两个颜色是否相等来猜测联动状态。
static func follows_body(recipe: FighterApprRecipe, part: FighterApprPartDefinition) -> bool:
	return BODY_COLOR_SLOTS.has(part.slot_id) and not part.color_mappings.is_empty() and not recipe.appr_part_colors[String(part.slot_id)].has(main_source(part))


## 取躯干首个源色的玩家目标色，作为全身默认主色。
static func body_color(recipe: FighterApprRecipe, library: FighterApprPartLibrary) -> String:
	var body := library.get_part(StringName(recipe.selected_appr_part_ids["00"]))
	return recipe.appr_part_colors["00"][main_source(body)]


## 合成实际绘制颜色：默认源色、身体主色继承、该部件的玩家覆盖；不改配方。
static func resolve(recipe: FighterApprRecipe, library: FighterApprPartLibrary, slot_id: StringName) -> Dictionary:
	var part := library.get_part(StringName(recipe.selected_appr_part_ids[String(slot_id)]))
	var result := part.color_mappings.duplicate()
	if follows_body(recipe, part):
		result[main_source(part)] = body_color(recipe, library)
	result.merge(recipe.appr_part_colors[String(slot_id)], true)
	return result


## 换装或改色时更新该精灵的配色表；不重建精灵、不读取原图，也不改变播放进度。
static func apply(sprite: Sprite2D, colors: Dictionary) -> void:
	if colors.is_empty():
		sprite.material = null
		return
	if sprite.material == null:
		var material := ShaderMaterial.new()
		material.shader = SHADER
		sprite.material = material
	var image := Image.create(colors.size(), 2, false, Image.FORMAT_RGBA8)
	var index := 0
	for source: String in colors:
		image.set_pixel(index, 0, Color(source))
		image.set_pixel(index, 1, Color(colors[source]))
		index += 1
	var material := sprite.material as ShaderMaterial
	material.set_shader_parameter("color_map", ImageTexture.create_from_image(image))
