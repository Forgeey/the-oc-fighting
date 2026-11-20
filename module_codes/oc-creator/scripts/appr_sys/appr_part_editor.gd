extends VBoxContainer
## 一个部件编辑板块：款式按六位前缀分组，花纹仅列当前款式已登记条目。
## 颜色使用RGB选择器，发送改色信号，由预览界面更新独立配方与材质。

signal part_selected(slot_id: StringName, part_id: Variant)
signal part_color_changed(slot_id: StringName, source: String, color: Color)
signal body_follow_changed(slot_id: StringName, enabled: bool)

const COLOR_MAP = preload("res://scripts/appr_sys/appr_color_map.gd")
const COLOR_BUTTON = preload("res://scripts/appr_sys/appr_color_button.gd")
const PART_TILE = preload("res://scripts/appr_sys/appr_part_tile.gd")

var slot_id: StringName
var parts: Array[FighterApprPartDefinition] = []
var recipe: FighterApprRecipe
var anim_library: FighterApprAnimLibrary
var part_library: FighterApprPartLibrary
var body_color_link: CheckBox
var style_tiles: Array[Button] = []
var pattern_tiles: Array[Button] = []
var color_fields: Array[ColorPickerButton] = []
var _patterns: HFlowContainer
var _colors: VBoxContainer
var _thumbnails: Dictionary = {}
var _style_parts: Dictionary = {}
var _pattern_group: ButtonGroup


#region 编辑块构建与刷新

## 绑定槽位与配方，按款式分组建立图片按钮，并创建固定的Pattern和颜色区域。
func setup(slot: FighterApprSlotDefinition, available: Array[FighterApprPartDefinition], draft: FighterApprRecipe, library: FighterApprAnimLibrary, part_catalog: FighterApprPartLibrary) -> void:
	slot_id = slot.slot_id
	parts = available
	recipe = draft
	anim_library = library
	part_library = part_catalog
	add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = slot.display_name
	title.add_theme_font_size_override("font_size", 17)
	add_child(title)
	var styles := _add_row("款式")
	var group := ButtonGroup.new()
	if slot.allow_empty:
		var empty := _add_tile(styles, group, null, 60)
		empty.set("empty_choice", true)
		empty.pressed.connect(_select_empty)
		style_tiles.append(empty)
	for part: FighterApprPartDefinition in parts:
		var prefix := String(part.part_id).left(6)
		if _style_parts.has(prefix):
			continue
		_style_parts[prefix] = part
		var tile := _add_tile(styles, group, part, 60)
		tile.set_meta("style_prefix", prefix)
		tile.pressed.connect(_select_style.bind(prefix))
		style_tiles.append(tile)
	_patterns = _add_row("Pattern")
	_colors = VBoxContainer.new()
	_colors.add_theme_constant_override("separation", 8)
	add_child(_colors)
	add_child(HSeparator.new())
	refresh()


## 根据当前配方更新款式高亮、花纹按钮与颜色控件，不改玩家选择。
func refresh() -> void:
	var selected: Variant = recipe.selected_appr_part_ids[String(slot_id)]
	for tile: Button in style_tiles:
		var id: Variant = tile.get("part_id")
		var active := selected == null and id == null
		if selected != null and id != null:
			active = String(selected).left(6) == String(id).left(6)
		tile.set_pressed_no_signal(active)
		tile.queue_redraw()
	_clear_children(_patterns)
	pattern_tiles.clear()
	_pattern_group = ButtonGroup.new()
	if selected != null:
		for part: FighterApprPartDefinition in parts:
			if String(part.part_id).left(6) != String(selected).left(6):
				continue
			var tile := _add_tile(_patterns, _pattern_group, part, 48)
			tile.set_pressed_no_signal(String(part.part_id) == selected)
			tile.pressed.connect(_select_pattern.bind(String(part.part_id)))
			pattern_tiles.append(tile)
	else:
		var empty := Label.new()
		empty.text = "—"
		empty.add_theme_color_override("font_color", Color("82907e"))
		_patterns.add_child(empty)
	_clear_children(_colors)
	color_fields.clear()
	body_color_link = null
	if selected != null:
		var part := part_library.get_part(StringName(selected))
		var linked := COLOR_MAP.follows_body(recipe, part)
		if COLOR_MAP.BODY_COLOR_SLOTS.has(slot_id) and not part.color_mappings.is_empty():
			body_color_link = CheckBox.new()
			body_color_link.text = "使用身体主色"
			body_color_link.button_pressed = linked
			body_color_link.add_theme_font_size_override("font_size", 13)
			body_color_link.toggled.connect(_on_body_follow_changed)
			_colors.add_child(body_color_link)
		var colors := COLOR_MAP.resolve(recipe, part_library, slot_id)
		var index := 0
		for source: String in colors:
			index += 1
			if linked and source == COLOR_MAP.main_source(part):
				continue
			var field := add_color_row(_colors, "Color %d" % index, source, colors[source])
			field.color_changed.connect(_on_color_changed.bind(source))
			color_fields.append(field)


## 统一启用或禁用款式、花纹按钮，并刷新缩略图的禁用效果。
func set_choices_disabled(value: bool) -> void:
	for tile: Button in style_tiles + pattern_tiles:
		tile.disabled = value
		tile.queue_redraw()


#endregion


#region 选择事件

## 通知预览界面清空本槽位；实际配方和角色由接收方更新。
func _select_empty() -> void:
	part_selected.emit(slot_id, null)


## 切换款式时选择该款首个已登记花纹；重复点击当前款式保留原花纹。
func _select_style(prefix: String) -> void:
	var selected: Variant = recipe.selected_appr_part_ids[String(slot_id)]
	if selected != null and String(selected).left(6) == prefix:
		return
	var part: FighterApprPartDefinition = _style_parts[prefix]
	part_selected.emit(slot_id, String(part.part_id))


## 选中另一花纹时发出完整部件ID，不另外保存pattern字段。
func _select_pattern(part_id: String) -> void:
	if recipe.selected_appr_part_ids[String(slot_id)] != part_id:
		part_selected.emit(slot_id, part_id)


#endregion


#region 控件与缩略图

## 由预览界面切换继承关系，重建本部位的独立选色控件。
func _on_body_follow_changed(enabled: bool) -> void:
	body_follow_changed.emit(slot_id, enabled)


## 转发本槽位的源色与新颜色；不重建正在打开的调色器。
func _on_color_changed(color: Color, source: String) -> void:
	part_color_changed.emit(slot_id, source, color)


## 创建左侧标签、右侧自动换行的选项行，并返回放置图片的容器。
func _add_row(label_text: String) -> HFlowContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 72
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("6f806a"))
	row.add_child(label)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	row.add_child(flow)
	return flow


## 建立图片选择按钮并加入互斥组；有部件时设置固定idle1缩略图。
func _add_tile(flow: HFlowContainer, group: ButtonGroup, part: FighterApprPartDefinition, side: int) -> Button:
	var tile := PART_TILE.new()
	tile.custom_minimum_size = Vector2(side, side)
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile.toggle_mode = true
	tile.button_group = group
	if part != null:
		tile.set("part_id", String(part.part_id))
		tile.set("thumbnail", _get_thumbnail(part))
	flow.add_child(tile)
	return tile


## 按部件ID缓存并复用idle1首帧缩略图，避免重复读取同一素材。
func _get_thumbnail(part: FighterApprPartDefinition) -> AtlasTexture:
	if not _thumbnails.has(part.part_id):
		_thumbnails[part.part_id] = PART_TILE.create_thumbnail(part.part_id, anim_library)
	return _thumbnails[part.part_id]


## 创建“部位标签、方形色块、只读Hex”一行；弹窗仍支持RGB／Hex编辑。
static func add_color_row(parent: Control, label_text: String, source: String, target: String) -> ColorPickerButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 72
	label.add_theme_font_size_override("font_size", 13)
	row.add_child(label)
	var picker := COLOR_BUTTON.new()
	picker.color = Color(target)
	picker.custom_minimum_size = Vector2(34, 34)
	picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picker.set_meta("source_color", source)
	picker.add_theme_font_size_override("font_size", 12)
	var hex_label := Label.new()
	hex_label.custom_minimum_size.x = 88
	hex_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hex_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hex_label.add_theme_font_size_override("font_size", 14)
	picker.hex_label = hex_label
	row.add_child(picker)
	row.add_child(hex_label)
	return picker


## 移出并延迟释放容器中的旧控件，为重建花纹或颜色行腾出位置。
func _clear_children(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

#endregion
