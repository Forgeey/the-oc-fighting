extends SceneTree
## 正常流程：通过部件选项信号换装，验证同帧接续、空选与预设隔离。

const PREVIEW = preload("res://scenes/appr_preview.tscn")


#region 测试入口与换装流程

## 延后启动预览测试，让SceneTree完成初始化。
func _initialize() -> void:
	_run.call_deferred()


## 测试页面、RGB选色控件、换装接续、空选和逐帧层次，确认公共预设不被修改。
func _run() -> void:
	var preview := PREVIEW.instantiate() as FighterApprPreview
	root.add_child(preview)
	var player := preview.player
	player.set_process(false)
	await process_frame
	assert(preview.recipe != FighterApprPreview.INITIAL_RECIPE)
	assert(preview.slot_editors.size() == 8)
	assert(player.part_sprites.size() == 14)
	assert(not player.part_sprites.has(&"18"))
	assert(player.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
	for slot_id in [&"00", &"01", &"03", &"04", &"05", &"06", &"10", &"18", &"19", &"20", &"21"]:
		assert(not preview.slot_editors.has(slot_id))
	assert(preview.page_buttons[1].button_pressed)
	assert(preview.page_buttons.size() == 5)
	assert(preview.page_buttons[2].text == "尾巴")
	assert(preview.leg_mode.button_pressed)
	assert(preview.leg_color_fields.is_empty())
	assert(preview.body_color_fields.size() == 1)
	assert(preview.slot_editors[&"02"].get("body_color_link").button_pressed)
	assert(preview.slot_editors[&"02"].get("color_fields").is_empty())
	var colors_before := preview.recipe.appr_part_colors.duplicate(true)
	preview.leg_mode.set_pressed(false)
	assert(preview.leg_color_fields.is_empty())
	preview.leg_mode.set_pressed(true)
	assert(preview.leg_color_fields.is_empty())
	assert(preview.recipe.appr_part_colors == colors_before)
	for color_field: Button in preview.body_color_fields + preview.leg_color_fields:
		assert(not color_field.disabled)
		assert(not color_field.edit_alpha)
	for slot_id in [&"02", &"11", &"13", &"15"]:
		var editor: Control = preview.slot_editors[slot_id]
		var parts := FighterApprPreview.PART_LIBRARY.get_parts_for_slot(slot_id)
		assert(editor.get("style_tiles").size() == parts.size())
		for tile: Button in editor.get("style_tiles"):
			assert(tile.get("part_id") != null)
			assert(not tile.get("empty_choice"))
	assert(preview.slot_editors[&"12"].get("style_tiles")[0].get("empty_choice"))
	assert(preview.slot_editors[&"16"].get("style_tiles")[0].get("empty_choice"))
	for editor: Control in preview.slot_editors.values():
		for tile: Button in editor.get("style_tiles") + editor.get("pattern_tiles"):
			assert(tile.text.is_empty())
			if tile.get("part_id") != null:
				var thumbnail: AtlasTexture = tile.get("thumbnail")
				assert(thumbnail.region.size.x > 0 and thumbnail.region.size.y > 0)
		for field: Button in editor.get("color_fields"):
			assert(not field.disabled)
			assert(not field.edit_alpha)
	assert(preview.slot_editors[&"11"].get("pattern_tiles").size() == 1)
	player.advance(5.0 / 34.0)
	assert(player.frame_tick == 5)
	_assert_synced(player)
	var body_sprite: Sprite2D = player.part_sprites[&"00"]
	var old_hair_texture: Texture2D = player.part_sprites[&"11"].texture
	_choose(preview, &"11", "11000202")
	assert(preview.recipe.selected_appr_part_ids["11"] == "11000202")
	assert(player.part_sprites[&"11"].texture != old_hair_texture)
	assert(player.part_sprites[&"00"] == body_sprite)
	assert(player.frame_tick == 5)
	assert(preview.recipe.appr_part_colors["11"] == FighterApprPreview.PART_LIBRARY.get_part(&"11000202").color_mappings)
	_assert_synced(player)
	_choose(preview, &"12", null)
	assert(not player.part_sprites.has(&"12"))
	assert(preview.recipe.selected_appr_part_ids["12"] == null)
	assert(not preview.recipe.appr_part_colors.has("12"))
	_choose(preview, &"12", "12000201")
	assert(player.part_sprites[&"12"].frame == 5)
	assert(player.frame_tick == 5)
	_choose(preview, &"13", "13000202")
	_choose(preview, &"15", "15000202")
	_choose(preview, &"16", null)
	assert(not player.part_sprites.has(&"16"))
	_choose(preview, &"16", "16000101")
	_choose(preview, &"07", "07000201")
	assert(preview.recipe.selected_appr_part_ids["09"] == null)
	assert(not player.part_sprites.has(&"09"))
	assert(not preview.recipe.appr_part_colors.has("09"))
	assert(preview.slot_editors[&"09"].get("style_tiles")[1].disabled)
	_choose(preview, &"07", "07000101")
	assert(not preview.slot_editors[&"09"].get("style_tiles")[1].disabled)
	_choose(preview, &"09", "09000101")
	assert(player.part_sprites[&"09"].frame == 5)
	_assert_synced(player)
	# 循环后中途换装也沿用统一帧，浮点采样累积不要求每个渲染帧等长。
	player.advance(17.0 / 34.0)
	assert(player.frame_tick == 22)
	_assert_synced(player)
	for index in range(20):
		_choose(preview, &"11", "11000101" if index % 2 == 0 else "11000202")
	assert(player.frame_tick == 22)
	_assert_synced(player)
	var original := FighterApprPreview.INITIAL_RECIPE
	assert(original.selected_appr_part_ids["11"] == "11000101")
	assert(original.selected_appr_part_ids["12"] == "12000101")
	assert(original.selected_appr_part_ids["07"] == "07000101")
	assert(original.selected_appr_part_ids["09"] == "09000101")
	preview.recipe.appr_part_colors["00"]["#FAE7C8"] = "#123456"
	assert(original.appr_part_colors["00"]["#FAE7C8"] == "#FAE7C8")
	preview.page_buttons[4].pressed.emit()
	assert(preview.page_buttons[4].button_pressed)
	assert(not preview.slot_editors[&"11"].is_visible_in_tree())
	preview.page_buttons[2].pressed.emit()
	assert(preview.slot_editors[&"15"].is_visible_in_tree())
	assert(not preview.slot_editors[&"11"].is_visible_in_tree())
	preview.page_buttons[3].pressed.emit()
	assert(preview.slot_editors[&"07"].is_visible_in_tree())
	preview.page_buttons[1].pressed.emit()
	assert(preview.slot_editors[&"11"].is_visible_in_tree())
	# 确认真实_process也能持续推进，不只是手动设置帧。
	# 用独立动画资源验证逐帧换层，不修改公共库或原idle素材。
	var horn_source := player.anim_library.get_anim(&"16000101", &"000001")
	var moving_horn := horn_source.duplicate() as FighterApprAnimDefinition
	moving_horn.frame_z_indices = PackedInt32Array([5, 5, 5, 5, 5, 5, 5, 5, 7, 7, 7, 7, 7, 7, 7, 7, 7])
	var test_library := FighterApprAnimLibrary.new()
	test_library.anims.assign(player.anim_library.anims)
	test_library.anims[test_library.anims.find(horn_source)] = moving_horn
	test_library.rebuild_indexes()
	player.anim_library = test_library
	player.refresh_part(&"16")
	assert(player.part_sprites[&"16"].z_index == 5)
	player.advance(4.0 / 34.0)
	assert(player.part_sprites[&"16"].z_index == 7)
	assert(horn_source.frame_z_indices[5] == 12)
	_assert_synced(player)
	var before := player.frame_tick
	player.set_process(true)
	await create_timer(0.15).timeout
	assert(player.frame_tick > before)
	_assert_synced(player)
	_test_idle1_thumbnail(preview)
	_test_pattern_choices(preview)
	preview.queue_free()
	await process_frame
	print("APPR_PREVIEW_SMOKE_OK: Idle at 34fps, required body parts, style/pattern blocks, RGB color pickers, grouped legs and live slot changes, per-frame Z, optional parts, iris placeholder and isolated draft.")
	quit(0)


#endregion


#region 缩略图与花纹测试

## 用不同播放动作验证：款式与花纹缩略图始终取idle1第0帧。
func _test_idle1_thumbnail(preview: FighterApprPreview) -> void:
	# 为预览提供不同动作／不同纹理；新建的选择块仍必须使用idle1首帧。
	var idle1 := FighterApprPreview.ANIM_LIBRARY.get_anim(&"11000101", &"000001")
	var other := idle1.duplicate() as FighterApprAnimDefinition
	other.action_id = &"000002"
	other.texture = FighterApprPreview.ANIM_LIBRARY.get_anim(&"15000202", &"000001").texture
	var library := FighterApprAnimLibrary.new()
	library.anims.assign(FighterApprPreview.ANIM_LIBRARY.anims)
	library.anims.append(other)
	library.rebuild_indexes()
	var viewer := FighterApprPlayer.new()
	viewer.action_id = other.action_id
	var draft := FighterApprRecipe.new()
	draft.selected_appr_part_ids = {"11": "11000101"}
	draft.appr_part_colors = {"11": {"#999999": "#999999"}}
	viewer.setup(draft, library, FighterApprPreview.PART_LIBRARY)
	viewer.advance(5.0 / 34.0)
	assert(viewer.part_sprites[&"11"].texture == other.texture)
	assert(viewer.part_sprites[&"11"].frame == 5)
	var editor := FighterApprPreview.PART_EDITOR.new()
	preview.add_child(editor)
	var parts: Array[FighterApprPartDefinition] = [FighterApprPreview.PART_LIBRARY.get_part(&"11000101")]
	editor.setup(FighterApprPreview.PART_LIBRARY.get_slot(&"11"), parts, draft, library, FighterApprPreview.PART_LIBRARY)
	var tile: Button = editor.style_tiles[0]
	var thumbnail: AtlasTexture = tile.get("thumbnail")
	assert(thumbnail.atlas == idle1.texture)
	assert(thumbnail.atlas != other.texture)
	var frame_size := Vector2i(int(idle1.texture.get_width() / idle1.frame_count), idle1.texture.get_height())
	var bounds := idle1.texture.get_image().get_region(Rect2i(Vector2i.ZERO, frame_size)).get_used_rect()
	assert(thumbnail.region == Rect2(bounds))
	viewer.advance(3.0 / 34.0)
	editor.refresh()
	assert(editor.pattern_tiles[0].get("thumbnail") == thumbnail)
	assert(thumbnail.region == Rect2(bounds))
	viewer.free()
	editor.queue_free()


## 用独立测试资源验证同款多花纹分组、颜色行更新及重复点击不重置花纹。
func _test_pattern_choices(preview: FighterApprPreview) -> void:
	# 同款多花纹仅作为独立测试资源，正式目录没有的素材不登记或伪造。
	var first := FighterApprPreview.PART_LIBRARY.get_part(&"11000101")
	var pattern := first.duplicate() as FighterApprPartDefinition
	pattern.part_id = &"11000102"
	pattern.color_mappings = {"#999999": "#999999", "#694D21": "#694D21"}
	var another := FighterApprPreview.PART_LIBRARY.get_part(&"11000202")
	var library := FighterApprAnimLibrary.new()
	library.anims.assign(FighterApprPreview.ANIM_LIBRARY.anims)
	var anim := FighterApprPreview.ANIM_LIBRARY.get_anim(first.part_id, &"000001").duplicate() as FighterApprAnimDefinition
	anim.part_id = pattern.part_id
	library.anims.append(anim)
	library.rebuild_indexes()
	var draft := FighterApprPreview.INITIAL_RECIPE.make_draft()
	var editor := FighterApprPreview.PART_EDITOR.new()
	preview.add_child(editor)
	var parts: Array[FighterApprPartDefinition] = [first, pattern, another]
	var part_catalog := FighterApprPartLibrary.new()
	part_catalog.parts.assign(FighterApprPreview.PART_LIBRARY.parts)
	part_catalog.parts.append(pattern)
	part_catalog.rebuild_indexes()
	editor.setup(FighterApprPreview.PART_LIBRARY.get_slot(&"11"), parts, draft, library, part_catalog)
	# 模拟接收花纹选择：只更新测试草稿，再刷新此测试编辑块。
	editor.part_selected.connect(func(slot_id: StringName, part_id: Variant) -> void:
		draft.selected_appr_part_ids[String(slot_id)] = part_id
		draft.appr_part_colors[String(slot_id)] = parts[1].color_mappings.duplicate()
		editor.refresh()
	)
	assert(editor.style_tiles.size() == 2)
	assert(editor.pattern_tiles.size() == 2)
	assert(editor.color_fields.size() == 1)
	editor.pattern_tiles[1].pressed.emit()
	assert(draft.selected_appr_part_ids["11"] == "11000102")
	assert(editor.style_tiles[0].button_pressed)
	assert(editor.pattern_tiles[1].button_pressed)
	assert(editor.color_fields.size() == 2)
	# 再点击当前款式不把已选花纹重置为该款首个条目。
	editor.style_tiles[0].pressed.emit()
	assert(draft.selected_appr_part_ids["11"] == "11000102")
	assert(FighterApprPreview.PART_LIBRARY.get_parts_for_slot(&"11").size() == 2)
	editor.queue_free()

#endregion


#region 测试辅助方法

## 模拟点击指定部件的款式按钮，并确认按钮已选中。
func _choose(preview: FighterApprPreview, slot_id: StringName, part_id: Variant) -> void:
	var editor: Control = preview.slot_editors[slot_id]
	for tile: Button in editor.get("style_tiles"):
		if tile.get("part_id") == part_id:
			tile.pressed.emit()
			assert(tile.button_pressed)
			return
	assert(false, "Test selection must exist in the style grid")


## 逐个确认已显示部件的动画帧和Z值都对应播放器的统一进度。
func _assert_synced(player: FighterApprPlayer) -> void:
	for slot_id: StringName in player.part_sprites:
		var part_id: StringName = StringName(player.recipe.selected_appr_part_ids[String(slot_id)])
		var anim := player.anim_library.get_anim(part_id, player.action_id)
		var sprite: Sprite2D = player.part_sprites[slot_id]
		assert(sprite.frame == player.frame_tick % anim.frame_count)
		assert(sprite.z_index == anim.frame_z_indices[sprite.frame])

#endregion
