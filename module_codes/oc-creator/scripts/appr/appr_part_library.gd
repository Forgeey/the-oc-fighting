class_name FighterApprPartLibrary
extends Resource
## 直接登记作者部件；33个槽位不等于33个已制作款式。

@export var slots: Array[Resource] = []
@export var parts: Array[Resource] = []
var _slots_by_id: Dictionary = {}
var _parts_by_id: Dictionary = {}


## 清空并从slots／parts重建ID -> Resource查询表；初次加载或修改登记／ID后调用。
## 只索引资源引用，不复制部件或扫描素材，也不在每帧调用。
func rebuild_indexes() -> void:
	_slots_by_id.clear()
	_parts_by_id.clear()
	for slot: FighterApprSlotDefinition in slots:
		_slots_by_id[slot.slot_id] = slot
	for part: FighterApprPartDefinition in parts:
		_parts_by_id[part.part_id] = part


## 按已登记的完整ID取得部件。
func get_part(id: StringName) -> FighterApprPartDefinition:
	return _parts_by_id[id]


## 按已登记的槽位ID取得槽位。
func get_slot(id: StringName) -> FighterApprSlotDefinition:
	return _slots_by_id[id]


## 返回该槽位已有款式；胡子等无素材槽自然返回空数组。
func get_parts_for_slot(id: StringName) -> Array[FighterApprPartDefinition]:
	var result: Array[FighterApprPartDefinition] = []
	for part: FighterApprPartDefinition in parts:
		if part.slot_id == id:
			result.append(part)
	return result
