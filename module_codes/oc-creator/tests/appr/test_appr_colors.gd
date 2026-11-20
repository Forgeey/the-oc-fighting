extends SceneTree
## 验证身体主色默认继承、显式独立颜色、恢复跟随、四肢分组和材质隔离。

const PREVIEW = preload("res://scenes/appr_preview.tscn")
const COLOR_MAP = preload("res://scripts/appr_sys/appr_color_map.gd")


## 延后开始，让场景节点和调色控件先完成初始化。
func _initialize() -> void:
	_run.call_deferred()


## 从真实选色信号与跟随勾选验证角色改色，并确认公共预设和另一角色不受影响。
func _run() -> void:
	var preview := PREVIEW.instantiate() as FighterApprPreview
	root.add_child(preview)
	var player := preview.player
	player.set_process(false)
	await process_frame
	player.advance(5.0 / 34.0)
	var recipe := preview.recipe
	var body: Sprite2D = player.part_sprites[&"00"]
	var material: Material = body.material
	assert(preview.leg_color_fields.is_empty())
	_assert_no_tooltips(preview)
	for slot_id in [&"01", &"02", &"03", &"04", &"05", &"06", &"16"]:
		assert(recipe.appr_part_colors[String(slot_id)].is_empty())
		_assert_main_color(player, slot_id, "#FAE7C8")
	_set_color(preview.body_color_fields[0], "#CC99EE")
	for slot_id in [&"00", &"01", &"02", &"03", &"04", &"05", &"06", &"16"]:
		_assert_main_color(player, slot_id, "#CC99EE")
	assert(body == player.part_sprites[&"00"] and material == body.material)
	assert(body.frame == 5 and player.frame_tick == 5)
	assert(player.part_sprites[&"07"].material == null)
	assert(body.material != player.part_sprites[&"01"].material)
	# 不以颜色值相等推断跟随；独立设成身体同色，之后仍应保持独立。
	var ear: Control = preview.slot_editors[&"02"]
	ear.get("body_color_link").set_pressed(false)
	assert(ear.get("color_fields").size() == 1)
	assert(recipe.appr_part_colors["02"]["#FAE7C8"] == "#CC99EE")
	_set_color(ear.get("color_fields")[0], "#CC99EE")
	_set_color(preview.body_color_fields[0], "#FFCC44")
	_assert_main_color(player, &"02", "#CC99EE")
	_assert_main_color(player, &"16", "#FFCC44")
	ear.get("body_color_link").set_pressed(true)
	assert(ear.get("color_fields").is_empty())
	assert(recipe.appr_part_colors["02"].is_empty())
	_assert_main_color(player, &"02", "#FFCC44")
	# 没有单独编辑时，源色不同的四条腿也直接使用身体主色。
	assert(preview.leg_mode.button_pressed)
	assert(preview.leg_color_fields.is_empty())
	var before := recipe.appr_part_colors.duplicate(true)
	preview.leg_mode.set_pressed(false)
	assert(recipe.appr_part_colors == before)
	assert(preview.leg_color_fields.is_empty())
	preview.leg_link_fields[&"03"].set_pressed(false)
	assert(preview.leg_color_fields.size() == 1)
	_set_color(preview.leg_color_fields[0], "#33CC88")
	_assert_main_color(player, &"03", "#33CC88")
	_assert_main_color(player, &"04", "#FFCC44")
	_set_color(preview.body_color_fields[0], "#DDAAFF")
	_assert_main_color(player, &"03", "#33CC88")
	_assert_main_color(player, &"04", "#DDAAFF")
	_assert_main_color(player, &"02", "#DDAAFF")
	# 用户切回统一模式后放弃腿主色覆盖，不再需要混合颜色状态。
	preview.leg_mode.set_pressed(true)
	assert(preview.leg_color_fields.is_empty())
	for slot_id in [&"03", &"04", &"05", &"06"]:
		assert(recipe.appr_part_colors[String(slot_id)].is_empty())
		_assert_main_color(player, slot_id, "#DDAAFF")
	_set_color(preview.body_color_fields[0], "#88BBCC")
	for slot_id in [&"03", &"04", &"05", &"06"]:
		_assert_main_color(player, slot_id, "#88BBCC")
	_set_color(preview.body_color_fields[0], "#DDAAFF")
	# 重装独角应默认继承当前身体颜色，不恢复成作者原稿色。
	preview.select_part(&"16", null)
	assert(not recipe.appr_part_colors.has("16"))
	preview.select_part(&"16", "16000101")
	assert(recipe.appr_part_colors["16"].is_empty())
	_assert_main_color(player, &"16", "#DDAAFF")
	# 鬃毛、花纹和虹膜不属于身体主色继承范围。
	preview.select_part(&"11", "11000202")
	var hair_fields: Array = preview.slot_editors[&"11"].get("color_fields")
	_set_color(hair_fields[0], "#2244DD")
	_set_color(hair_fields[1], "#FF55AA")
	_set_color(hair_fields[2], "#112277")
	_set_color(preview.slot_editors[&"09"].get("color_fields")[0], "#44BBEE")
	_set_color(preview.body_color_fields[0], "#99CCAA")
	assert(recipe.appr_part_colors["11"] == {"#999999": "#2244DD", "#694D21": "#FF55AA", "#5F5F5F": "#112277"})
	assert(recipe.appr_part_colors["09"]["#EBA573"] == "#44BBEE")
	_assert_palette(player, &"11", player.get_part_colors(&"11"))
	preview.select_part(&"07", "07000201")
	assert(not player.part_sprites.has(&"09"))
	_set_color(preview.slot_editors[&"07"].get("color_fields")[0], "#8877CC")
	_assert_palette(player, &"07", player.get_part_colors(&"07"))
	preview.select_part(&"12", null)
	assert(preview.slot_editors[&"12"].get("color_fields").is_empty())
	preview.select_part(&"12", "12000201")
	assert(preview.slot_editors[&"12"].get("color_fields").size() == 2)
	var second_recipe := FighterApprPreview.INITIAL_RECIPE.make_draft()
	var second := FighterApprPlayer.new()
	second.setup(second_recipe, FighterApprPreview.ANIM_LIBRARY, FighterApprPreview.PART_LIBRARY)
	_assert_main_color(second, &"02", "#FAE7C8")
	assert(second.part_sprites[&"00"].material != body.material)
	var data := recipe.to_dictionary()
	assert(data.appr_part_colors["00"]["#FAE7C8"] == "#99CCAA")
	assert(data.appr_part_colors["02"].is_empty())
	assert(FighterApprPreview.INITIAL_RECIPE.appr_part_colors["00"]["#FAE7C8"] == "#FAE7C8")
	assert(player.frame_tick == 5)
	_test_hex_input(preview)
	_test_wing_inheritance()
	second.free()
	preview.queue_free()
	await process_frame
	print("APPR_COLORS_SMOKE_OK: Default body inheritance, explicit same-color override, restore follow, unified/individual legs, wing details, material isolation and live idle.")
	quit(0)


## Hex和RGB输入保留，颜色名称不再参与解析，也不显示名称输入提示。
func _test_hex_input(preview: FighterApprPreview) -> void:
	var button: ColorPickerButton = preview.body_color_fields[0]
	var input: LineEdit = button.get("hex_input")
	assert(button.get_picker().sliders_visible)
	assert(input.editable and input.tooltip_text.is_empty() and input.placeholder_text.is_empty())
	input.text = "3366AA"
	input.text_submitted.emit(input.text)
	assert(preview.recipe.appr_part_colors["00"]["#FAE7C8"] == "#3366AA")
	_assert_main_color(preview.player, &"02", "#3366AA")
	assert(button.get("hex_label").text == "#3366aa")
	input.text = "#4488cc"
	input.focus_exited.emit()
	assert(preview.recipe.appr_part_colors["00"]["#FAE7C8"] == "#4488CC")
	input.text = "red"
	input.text_submitted.emit(input.text)
	assert(preview.recipe.appr_part_colors["00"]["#FAE7C8"] == "#4488CC")
	assert(input.text == "4488CC")
	assert(button.get("hex_label").text == "#4488cc")
	input.text = "yellow"
	input.focus_exited.emit()
	assert(preview.recipe.appr_part_colors["00"]["#FAE7C8"] == "#4488CC")
	assert(input.text == "4488CC")
	_set_color(button, "#7799BB")
	assert(input.text == "7799BB")
	assert(button.get("hex_label").text == "#7799bb")


## 用独立测试资源验证尚未绘制的翼槽继承；不向正式目录登记虚构翼素材。
func _test_wing_inheritance() -> void:
	var wing := FighterApprPartDefinition.new()
	wing.slot_id = &"17"
	wing.part_id = &"17000101"
	wing.color_mappings = {"#11AA77": "#11AA77", "#FFCC00": "#FFCC00"}
	var parts := FighterApprPartLibrary.new()
	parts.parts.assign(FighterApprPreview.PART_LIBRARY.parts)
	parts.parts.append(wing)
	parts.rebuild_indexes()
	var anim := FighterApprPreview.ANIM_LIBRARY.get_anim(&"16000101", &"000001").duplicate() as FighterApprAnimDefinition
	anim.part_id = wing.part_id
	var anims := FighterApprAnimLibrary.new()
	anims.anims.assign(FighterApprPreview.ANIM_LIBRARY.anims)
	anims.anims.append(anim)
	anims.rebuild_indexes()
	var draft := FighterApprPreview.INITIAL_RECIPE.make_draft()
	draft.selected_appr_part_ids["17"] = String(wing.part_id)
	draft.appr_part_colors["17"] = COLOR_MAP.initial_colors(wing)
	draft.appr_part_colors["00"]["#FAE7C8"] = "#88CCFF"
	var viewer := FighterApprPlayer.new()
	viewer.setup(draft, anims, parts)
	assert(viewer.get_part_colors(&"17") == {"#11AA77": "#88CCFF", "#FFCC00": "#FFCC00"})
	draft.appr_part_colors["17"]["#11AA77"] = "#CC4488"
	draft.appr_part_colors["00"]["#FAE7C8"] = "#99EEBB"
	viewer.refresh_colors(&"17")
	viewer.refresh_body_colors()
	assert(viewer.get_part_colors(&"17")["#11AA77"] == "#CC4488")
	draft.appr_part_colors["17"].erase("#11AA77")
	viewer.refresh_body_colors()
	_assert_main_color(viewer, &"17", "#99EEBB")
	assert(viewer.get_part_colors(&"17")["#FFCC00"] == "#FFCC00")
	viewer.free()


## 模拟真实选色信号，让编辑界面更新配方和材质，而非直接绕过界面写颜色。
func _set_color(picker: ColorPickerButton, html: String) -> void:
	assert(not picker.disabled and not picker.edit_alpha and not picker.edit_intensity)
	assert(not picker.get_picker().hex_visible)
	assert(picker.get_picker().sliders_visible)
	assert(not picker.get_picker().color_modes_visible)
	picker.color = Color(html)
	picker.color_changed.emit(picker.color)
	assert(picker.text.is_empty())
	assert(picker.get("hex_label").text == html.to_lower())
	assert(picker.get("hex_label").visible)
	assert(picker.get("hex_label").get_parent() == picker.get_parent())
	assert(picker.custom_minimum_size == Vector2(34, 34))
	_assert_no_tooltips(picker.get_picker())
	assert(picker.get("hex_input").text == html.trim_prefix("#").to_upper())


## 核对该部位的有效主色和材质色表，不要求继承色重复存入角色配方。
func _assert_main_color(player: FighterApprPlayer, slot_id: StringName, target: String) -> void:
	var part := player.part_library.get_part(StringName(player.recipe.selected_appr_part_ids[String(slot_id)]))
	var colors := player.get_part_colors(slot_id)
	assert(colors[COLOR_MAP.main_source(part)] == target)
	_assert_palette(player, slot_id, colors)


## 对照有效绘制颜色验证两行GPU色表，确保源色和目标色上传一致。
func _assert_palette(player: FighterApprPlayer, slot_id: StringName, colors: Dictionary) -> void:
	var material := player.part_sprites[slot_id].material as ShaderMaterial
	var texture := material.get_shader_parameter("color_map") as ImageTexture
	var image := texture.get_image()
	assert(image.get_width() == colors.size() and image.get_height() == 2)
	var index := 0
	for source: String in colors:
		assert(image.get_pixel(index, 0).to_html(false).to_upper() == source.trim_prefix("#"))
		assert(image.get_pixel(index, 1).to_html(false).to_upper() == String(colors[source]).trim_prefix("#"))
		index += 1


## 所有已构建UI控件均不带悬停提示；只在正常流程测试中遍历，不加入运行时校验。
func _assert_no_tooltips(node: Node) -> void:
	if node is Control:
		assert(node.tooltip_text.is_empty())
	for child: Node in node.get_children():
		_assert_no_tooltips(child)
