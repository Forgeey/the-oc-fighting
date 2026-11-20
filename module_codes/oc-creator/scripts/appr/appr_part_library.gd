class_name FighterApprPartLibrary
extends Resource
## 直接登记作者部件；33个槽位不等于33个已制作款式。

@export var slots: Array[Resource] = []
@export var parts: Array[Resource] = []
var _slots_by_id: Dictionary = {}
var _parts_by_id: Dictionary = {}


## 从slots和parts重建ID到资源的查询表；仅保存引用，不复制素材或校验配置。
func rebuild_indexes() -> void:
	_slots_by_id.clear()
	_parts_by_id.clear()
	for slot: FighterApprSlotDefinition in slots:
		_slots_by_id[slot.slot_id] = slot
	for part: FighterApprPartDefinition in parts:
		_parts_by_id[part.part_id] = part


## 通过完整部件ID，从已建立的索引中取得部件定义。
func get_part(id: StringName) -> FighterApprPartDefinition:
	return _parts_by_id[id]


## 通过两位槽位ID，从已建立的索引中取得槽位定义。
func get_slot(id: StringName) -> FighterApprSlotDefinition:
	return _slots_by_id[id]


## 遍历部件列表，返回属于指定槽位的所有款式；没有素材时返回空数组。
func get_parts_for_slot(id: StringName) -> Array[FighterApprPartDefinition]:
	var result: Array[FighterApprPartDefinition] = []
	for part: FighterApprPartDefinition in parts:
		if part.slot_id == id:
			result.append(part)
	return result
