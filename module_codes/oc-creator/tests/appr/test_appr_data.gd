extends SceneTree
## 仅覆盖正常数据用法；不测试非法输入、不扫描素材、不做配置预检。


## 延后启动数据测试，让SceneTree完成初始化。
func _initialize() -> void:
	_run.call_deferred()


## 测试资源查询、颜色字典、逐帧Z与配方复制等正常数据流程，完成后退出。
func _run() -> void:
	var library := load("res://resource/appr/appr_part_library.tres") as FighterApprPartLibrary
	library.rebuild_indexes()
	assert(library.slots.size() == 34)
	assert(library.parts.size() == 19)
	var anim_library := load("res://resource/appr/appr_anim_library.tres") as FighterApprAnimLibrary
	anim_library.rebuild_indexes()
	assert(anim_library.anims.size() == 19)
	for slot_id in [&"02", &"11", &"13", &"15"]:
		assert(not library.get_slot(slot_id).allow_empty)
	assert(library.get_slot(&"12").allow_empty)
	assert(library.get_slot(&"14").allow_empty)
	assert(library.get_slot(&"17").slot_name == &"wings")
	assert(library.get_slot(&"18").slot_name == &"mouth")
	assert(library.get_slot(&"19").slot_name == &"beard_upper")
	assert(library.get_slot(&"20").slot_name == &"beard_lower")
	assert(library.get_slot(&"21").slot_name == &"hat")
	assert(library.get_slot(&"22").slot_name == &"glasses")
	assert(library.get_slot(&"33").slot_name == &"legwear_hind_right")
	for slot_id in [&"18", &"19", &"20"]:
		assert(library.get_slot(slot_id).allow_empty)
		assert(library.get_parts_for_slot(slot_id).is_empty())
	assert(library.get_parts_for_slot(&"11").size() == 2)
	assert(library.get_parts_for_slot(&"12").size() == 2)
	assert(library.get_parts_for_slot(&"13").size() == 2)
	assert(library.get_parts_for_slot(&"15").size() == 2)
	assert(library.get_parts_for_slot(&"07").size() == 2)
	assert(library.get_slot(&"09").slot_name == &"iris_left")
	assert(library.get_slot(&"10").slot_name == &"iris_right")
	assert(library.get_slot(&"09").allow_empty)
	assert(library.get_parts_for_slot(&"09").size() == 1)
	assert(library.get_parts_for_slot(&"10").is_empty())
	var iris := library.get_part(&"09000101")
	assert(iris.color_mappings["#EBA573"] == "#EBA573")
	assert(library.get_part(&"07000101").color_mappings.is_empty())
	var iris_anim := anim_library.get_anim(&"09000101", &"000001")
	var normal_eye_anim := anim_library.get_anim(&"07000101", &"000001")
	assert(iris_anim.texture == normal_eye_anim.texture)
	assert(iris_anim.frame_count == normal_eye_anim.frame_count)
	assert(iris_anim.frame_z_indices[0] > normal_eye_anim.frame_z_indices[0])
	# Direct source -> target dictionaries; each character edits its own copy.
	var hair := library.get_part(&"11000202")
	assert(hair.color_mappings.size() == 3)
	assert(hair.color_mappings["#999999"] == "#999999")
	assert(hair.color_mappings["#694D21"] == "#694D21")
	assert(hair.color_mappings["#5F5F5F"] == "#5F5F5F")
	assert(not hair.color_mappings.has("#000000"))
	var selected_colors := hair.color_mappings.duplicate()
	selected_colors["#999999"] = "#123456"
	selected_colors["#694D21"] = "#ABCDEF"
	assert(hair.color_mappings["#999999"] == "#999999")
	assert(hair.color_mappings["#694D21"] == "#694D21")
	assert(selected_colors["#999999"] == "#123456")
	assert(selected_colors["#694D21"] == "#ABCDEF")
	assert(selected_colors["#5F5F5F"] == "#5F5F5F")
	var eye := library.get_part(&"07000201")
	assert(eye.color_mappings["#694D21"] == "#694D21")
	assert(not eye.color_mappings.has("#FAE7C8"))
	var anim := anim_library.get_anim(&"11000202", &"000001")
	assert(anim.get_asset_key() == &"11000202000001")
	assert(FighterApprAnimDefinition.PLAYBACK_FPS == 34)
	assert(anim.frame_count == 17)
	assert(anim.frame_z_indices.size() == anim.frame_count)
	assert(anim.frame_z_indices[0] == 10)
	assert(anim.frame_z_indices[16] == 10)
	assert(anim.texture.get_size() == Vector2(3944, 263))
	var sprite := Sprite2D.new()
	sprite.texture = anim.texture
	sprite.hframes = anim.frame_count
	sprite.centered = false
	sprite.frame = 16
	sprite.z_index = anim.frame_z_indices[sprite.frame]
	assert(sprite.z_index == 10)
	assert(sprite.hframes == 17)
	assert(sprite.frame_coords == Vector2i(16, 0))
	assert(sprite.get_rect().size == Vector2(232, 263))
	sprite.free()
	for part: FighterApprPartDefinition in library.parts:
		var item := anim_library.get_anim(part.part_id, &"000001")
		assert(item.part_id == part.part_id)
		assert(item.frame_count == 17)
		assert(item.frame_z_indices.size() == item.frame_count)
		assert(item.texture.get_size() == Vector2(3944, 263))
	# A separate action can be registered in an independent library without editing its part definition.
	var extra := FighterApprAnimDefinition.new()
	extra.part_id = &"11000202"
	extra.action_id = &"000002"
	extra.texture = anim.texture
	extra.frame_count = anim.frame_count
	extra.frame_z_indices = anim.frame_z_indices.duplicate()
	var alternate := FighterApprAnimLibrary.new()
	alternate.anims.assign(anim_library.anims)
	alternate.anims.append(extra)
	alternate.rebuild_indexes()
	assert(alternate.get_anim(&"11000202", &"000002") == extra)
	assert(alternate.get_anim(&"11000202", &"000001") == anim)
	assert(anim_library.anims.size() == 19)
	assert(alternate.anims.size() == 20)
	# One animation can move its horn behind and then in front of the head.
	var head := anim_library.get_anim(&"01000101", &"000001")
	var horn_source := anim_library.get_anim(&"16000101", &"000001")
	var horn := horn_source.duplicate() as FighterApprAnimDefinition
	horn.frame_z_indices = PackedInt32Array([5, 5, 5, 5, 5, 5, 5, 5, 7, 7, 7, 7, 7, 7, 7, 7, 7])
	assert(horn.frame_z_indices.size() == horn.frame_count)
	var horn_sprite := Sprite2D.new()
	horn_sprite.texture = horn.texture
	horn_sprite.hframes = horn.frame_count
	for frame_index in range(horn.frame_count):
		horn_sprite.frame = frame_index
		horn_sprite.z_index = horn.frame_z_indices[horn_sprite.frame]
		if frame_index < 8:
			assert(horn_sprite.z_index < head.frame_z_indices[frame_index])
		else:
			assert(horn_sprite.z_index > head.frame_z_indices[frame_index])
	assert(horn_source.frame_z_indices[0] == 12)
	assert(horn_source.frame_z_indices[16] == 12)
	horn_sprite.free()
	var first := load("res://resource/appr/presets/idle1.tres") as FighterApprRecipe
	var second := load("res://resource/appr/presets/idle2.tres") as FighterApprRecipe
	for preset in [first, second]:
		assert(preset.selected_appr_part_ids.size() == library.slots.size())
		for slot: FighterApprSlotDefinition in library.slots:
			assert(preset.selected_appr_part_ids.has(String(slot.slot_id)))
		for slot_id in ["18", "19", "20"]:
			assert(preset.selected_appr_part_ids[slot_id] == null)
			assert(not preset.appr_part_colors.has(slot_id))
	for slot_id in ["02", "11", "13", "15"]:
		assert(first.selected_appr_part_ids[slot_id] != null)
		assert(second.selected_appr_part_ids[slot_id] != null)
	assert(second.appr_part_colors["11"] == hair.color_mappings)
	assert(first.appr_part_colors["00"] == library.get_part(&"00000101").color_mappings)
	assert(first.selected_appr_part_ids["09"] == "09000101")
	assert(first.selected_appr_part_ids["10"] == null)
	assert(second.selected_appr_part_ids["09"] == null)
	assert(second.selected_appr_part_ids["10"] == null)
	var iris_draft := first.make_draft()
	iris_draft.appr_part_colors["09"]["#EBA573"] = "#4488CC"
	assert(first.appr_part_colors["09"]["#EBA573"] == "#EBA573")
	assert(iris.color_mappings["#EBA573"] == "#EBA573")
	assert(iris_draft.appr_part_colors["07"].is_empty())
	assert(iris_draft.to_dictionary().appr_part_colors["09"]["#EBA573"] == "#4488CC")
	assert(iris_draft.character_name == first.character_name)
	iris_draft.character_name = "Blue Iris Pony"
	assert(first.character_name == "idle1 原始外观预设")
	assert(iris_draft.to_dictionary().character_name == "Blue Iris Pony")
	var draft := first.make_draft()
	draft.appr_part_colors["00"]["#FAE7C8"] = "#123456"
	assert(first.appr_part_colors["00"]["#FAE7C8"] == "#FAE7C8")
	assert(library.get_part(&"00000101").color_mappings["#FAE7C8"] == "#FAE7C8")
	for slot in ["07", "13", "15"]:
		draft.selected_appr_part_ids[slot] = second.selected_appr_part_ids[slot]
		draft.appr_part_colors[slot] = second.appr_part_colors[slot].duplicate(true)
	draft.selected_appr_part_ids["12"] = null
	draft.appr_part_colors.erase("12")
	assert(draft.selected_appr_part_ids["07"] == "07000201")
	assert(draft.selected_appr_part_ids["11"] == first.selected_appr_part_ids["11"])
	assert(first.selected_appr_part_ids["12"] == "12000101")
	var data := draft.to_dictionary()
	assert(data.cm == null)
	assert(data.character_name == draft.character_name)
	assert(data.selected_appr_part_ids["12"] == null)
	data.appr_part_colors["00"]["#FAE7C8"] = "#112233"
	assert(draft.appr_part_colors["00"]["#FAE7C8"] == "#123456")
	print("APPR_DATA_SMOKE_OK: Independent part/anim libraries, compound-key lookup, atlas data, per-frame Z ordering, direct color dictionaries, iris placeholder, optional slots and isolated drafts.")
	quit(0)
