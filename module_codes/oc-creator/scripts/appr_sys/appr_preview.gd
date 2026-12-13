class_name FighterApprPreview
extends Control
## 部件选项板块：款式、花纹与实时颜色编辑；UI分组不改变配方按槽保存的结构。

const PART_LIBRARY = preload("res://resource/appr/appr_part_library.tres")
const ANIM_LIBRARY = preload("res://resource/appr/appr_anim_library.tres")
const INITIAL_RECIPE = preload("res://resource/appr/presets/idle1.tres")
const COLOR_MAP = preload("res://scripts/appr_sys/appr_color_map.gd")
const PART_EDITOR = preload("res://scripts/appr_sys/appr_part_editor.gd")
const PAGE_NAMES = ["身体", "鬃毛", "尾巴", "面部", "配饰"]

@onready var player: FighterApprPlayer = %Player
@onready var stage: SubViewportContainer = %Stage
@onready var page_list: VBoxContainer = %PageList
@onready var tabs: HBoxContainer = %Tabs

var recipe: FighterApprRecipe
var slot_editors: Dictionary = {}
var page_buttons: Array[Button] = []
var body_color_fields: Array[ColorPickerButton] = []
var leg_color_fields: Array[ColorPickerButton] = []
var leg_mode: CheckBox
var leg_link_fields: Dictionary = {}
var _leg_colors: VBoxContainer
var _pages: Array[VBoxContainer] = []


#region 初始化与角色选择

## 建立资源索引与独立草稿，装配角色和编辑页面，默认打开鬃毛页。
func _ready() -> void:
	get_window().min_size = Vector2i(1024, 720)
	PART_LIBRARY.rebuild_indexes()
	ANIM_LIBRARY.rebuild_indexes()
	recipe = INITIAL_RECIPE.make_draft()
	player.setup(recipe, ANIM_LIBRARY, PART_LIBRARY)
	_build_pages()
	_update_iris_editor()
	stage.resized.connect(_place_player)
	show_page(1)
	_place_player.call_deferred()


## 更新槽位与默认配色并接续播放；换非正常眼时清空占位虹膜。
func select_part(slot_id: StringName, part_id: Variant) -> void:
	var key := String(slot_id)
	recipe.selected_appr_part_ids[key] = part_id
	if part_id == null:
		recipe.appr_part_colors.erase(key)
	else:
		var part := PART_LIBRARY.get_part(StringName(part_id))
		recipe.appr_part_colors[key] = COLOR_MAP.initial_colors(part)
	player.refresh_part(slot_id)
	slot_editors[slot_id].refresh()
	# 当前虹膜借用完整正常眼；换纽扣眼时不能继续叠加这张占位图。
	if slot_id == &"07":
		if part_id != "07000101":
			recipe.selected_appr_part_ids["09"] = null
			recipe.appr_part_colors.erase("09")
			player.refresh_part(&"09")
			slot_editors[&"09"].refresh()
		_update_iris_editor()


## 修改该槽位源色的目标RGB，只更新材质；不重建精灵或重置动画。
func set_part_color(slot_id: StringName, source: String, color: Color) -> void:
	recipe.appr_part_colors[String(slot_id)][source] = "#" + color.to_html(false).to_upper()
	player.refresh_colors(slot_id)
	if slot_id == &"00":
		player.refresh_body_colors()
		_show_leg_colors(leg_mode.button_pressed)


## 身体主色只保存一份；所有未单独覆盖的身体部位由播放器即时解析并跟随。
func _set_body_color(color: Color, source: String) -> void:
	set_part_color(&"00", source, color)


## 切换一处身体部位的继承状态；独立时复制当前显示色，恢复跟随时删除覆盖键。
func set_body_follow(slot_id: StringName, enabled: bool) -> void:
	var part := PART_LIBRARY.get_part(StringName(recipe.selected_appr_part_ids[String(slot_id)]))
	var source := COLOR_MAP.main_source(part)
	if enabled:
		recipe.appr_part_colors[String(slot_id)].erase(source)
	else:
		recipe.appr_part_colors[String(slot_id)][source] = player.get_part_colors(slot_id)[source]
	player.refresh_colors(slot_id)
	if slot_editors.has(slot_id):
		slot_editors[slot_id].refresh()


## 回到统一模式即清除腿主色覆盖并恢复身体色；分腿模式才提供独立调色。
func _set_leg_mode(unified: bool) -> void:
	if unified:
		for key in ["03", "04", "05", "06"]:
			set_body_follow(StringName(key), true)
	_show_leg_colors(unified)


## 分别编辑时切换单条腿的继承，取消跟随后才能显示该腿主色选择器。
func _set_leg_follow(enabled: bool, key: String) -> void:
	set_body_follow(StringName(key), enabled)
	_show_leg_colors(false)


## 仅修改指定腿的主源色，不影响其他腿或身体主色。
func _set_leg_main_color(color: Color, key: String) -> void:
	var part := PART_LIBRARY.get_part(StringName(recipe.selected_appr_part_ids[key]))
	set_part_color(StringName(key), COLOR_MAP.main_source(part), color)


## 四肢花纹等非主色仍按自己的源色编辑，不受身体主色继承影响。
func _set_leg_detail_color(color: Color, source: String, key: String) -> void:
	set_part_color(StringName(key), source, color)

#endregion


#region 页面与部件布局

## 只显示指定分类页并更新页签高亮，将滚动位置移回顶部。
func show_page(index: int) -> void:
	for i in range(_pages.size()):
		_pages[i].visible = i == index
		page_buttons[i].set_pressed_no_signal(i == index)
	%PartScroll.scroll_vertical = 0


## 创建五个分类页，再按身体、鬃毛、尾巴、面部和配饰组织选项。
func _build_pages() -> void:
	var group := ButtonGroup.new()
	for index in range(PAGE_NAMES.size()):
		var tab := Button.new()
		tab.text = PAGE_NAMES[index]
		tab.add_theme_font_size_override("font_size", 14)
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(show_page.bind(index))
		tabs.add_child(tab)
		page_buttons.append(tab)
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", 18)
		page_list.add_child(page)
		_pages.append(page)
	_build_body_options()
	_add_slot_editors(_pages[0], ["02", "16", "17"])
	_add_slot_editors(_pages[1], ["11", "12", "13", "14", "19", "20"])
	_add_slot_editors(_pages[2], ["15"])
	_add_slot_editors(_pages[3], ["07", "08", "09", "10", "18"])
	_add_slot_editors(_pages[4], ["21", "22", "23", "24", "25", "26", "27", "28", "29", "30", "31", "32", "33"])
	if _pages[4].get_child_count() == 0:
		var empty := Label.new()
		empty.text = "暂无配饰素材"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", Color("82907e"))
		empty.custom_minimum_size.y = 80
		_pages[4].add_child(empty)


## 创建身体选色控件和四肢分组开关，不显示身体或头部的款式选择器。
func _build_body_options() -> void:
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	_pages[0].add_child(body)
	_add_heading(body, "身体")
	# 目前身体和头没有款式需求；展示身体配色位置，不绘制不可编辑的款式选择器。
	var colors: Dictionary = recipe.appr_part_colors["00"]
	for source: String in colors:
		var field := PART_EDITOR.add_color_row(body, "主色" if body_color_fields.is_empty() else "Color %d" % (body_color_fields.size() + 1), source, colors[source])
		field.color_changed.connect(_set_body_color.bind(source))
		body_color_fields.append(field)
	body.add_child(HSeparator.new())
	var legs := VBoxContainer.new()
	legs.add_theme_constant_override("separation", 10)
	_pages[0].add_child(legs)
	_add_heading(legs, "四肢")
	leg_mode = CheckBox.new()
	leg_mode.text = "四条腿统一编辑"
	leg_mode.button_pressed = true
	for key in ["03", "04", "05", "06"]:
		var part := PART_LIBRARY.get_part(StringName(recipe.selected_appr_part_ids[key]))
		if not COLOR_MAP.follows_body(recipe, part):
			leg_mode.button_pressed = false
	leg_mode.add_theme_font_size_override("font_size", 13)
	leg_mode.toggled.connect(_set_leg_mode)
	legs.add_child(leg_mode)
	_leg_colors = VBoxContainer.new()
	_leg_colors.add_theme_constant_override("separation", 8)
	legs.add_child(_leg_colors)
	_show_leg_colors(leg_mode.button_pressed)
	legs.add_child(HSeparator.new())


## 统一时仅使用身体主色；分腿时逐条展示跟随开关与独立色块，不合并不同颜色。
func _show_leg_colors(unified: bool) -> void:
	for child: Node in _leg_colors.get_children():
		_leg_colors.remove_child(child)
		child.queue_free()
	leg_color_fields.clear()
	leg_link_fields.clear()
	for key in ["03", "04", "05", "06"]:
		if not unified:
			var slot := PART_LIBRARY.get_slot(StringName(key))
			var part := PART_LIBRARY.get_part(StringName(recipe.selected_appr_part_ids[key]))
			var follow := COLOR_MAP.follows_body(recipe, part)
			var checkbox := _add_leg_follow(slot.display_name + " · 使用身体主色", follow, key)
			leg_link_fields[StringName(key)] = checkbox
			if not follow:
				var source := COLOR_MAP.main_source(part)
				var field := PART_EDITOR.add_color_row(_leg_colors, slot.display_name, source, player.get_part_colors(StringName(key))[source])
				field.set_meta("slot_id", key)
				field.color_changed.connect(_set_leg_main_color.bind(key))
				leg_color_fields.append(field)
		_add_leg_details(key)


## 为单条腿创建主色跟随勾选，不另存重复的布尔状态。
func _add_leg_follow(title: String, enabled: bool, key: String) -> CheckBox:
	var checkbox := CheckBox.new()
	checkbox.text = title
	checkbox.button_pressed = enabled
	checkbox.add_theme_font_size_override("font_size", 13)
	checkbox.toggled.connect(_set_leg_follow.bind(key))
	_leg_colors.add_child(checkbox)
	return checkbox


## 花纹若有额外颜色则独立显示；身体主色只负责首个源色，不覆盖其余花纹。
func _add_leg_details(key: String) -> void:
	var part := PART_LIBRARY.get_part(StringName(recipe.selected_appr_part_ids[key]))
	var source := COLOR_MAP.main_source(part)
	var colors := player.get_part_colors(StringName(key))
	var index := 0
	for detail: String in colors:
		index += 1
		if detail == source:
			continue
		var slot := PART_LIBRARY.get_slot(StringName(key))
		var field := PART_EDITOR.add_color_row(_leg_colors, slot.display_name + " %d" % index, detail, colors[detail])
		field.color_changed.connect(_set_leg_detail_color.bind(detail, key))
		leg_color_fields.append(field)


## 为有素材的槽位建立部件编辑块，并把选择信号接到换装方法。
func _add_slot_editors(page: VBoxContainer, keys: Array) -> void:
	for key: String in keys:
		var slot := PART_LIBRARY.get_slot(StringName(key))
		var parts := PART_LIBRARY.get_parts_for_slot(slot.slot_id)
		if parts.is_empty():
			continue
		var editor := PART_EDITOR.new()
		page.add_child(editor)
		editor.setup(slot, parts, recipe, ANIM_LIBRARY, PART_LIBRARY)
		editor.part_selected.connect(select_part)
		editor.part_color_changed.connect(set_part_color)
		editor.body_follow_changed.connect(set_body_follow)
		slot_editors[slot.slot_id] = editor


## 向指定容器添加简短的部件板块标题。
func _add_heading(parent: Control, title: String) -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 17)
	parent.add_child(label)


#endregion


#region 预览显示

## 只有正常左眼允许选择当前完整眼睛占位虹膜，避免盖住纽扣眼。
func _update_iris_editor() -> void:
	slot_editors[&"09"].set_choices_disabled(recipe.selected_appr_part_ids["07"] != "07000101")


## 依据展示区大小选择整数像素缩放，并用共用脚底锚点摆放整名角色。
func _place_player() -> void:
	var zoom := clampi(int(minf(stage.size.x / 180.0, stage.size.y / 150.0)), 2, 5)
	player.scale = Vector2(zoom, zoom)
	player.position = Vector2(floor(stage.size.x * 0.5 - 126 * zoom), floor(stage.size.y * 0.76 - 152 * zoom))

#endregion
