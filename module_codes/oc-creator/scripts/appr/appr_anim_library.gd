class_name FighterApprAnimLibrary
extends Resource
## 外观动画的唯一登记来源：完整部件ID在前、动作ID在后；不依赖部件目录。

@export var anims: Array[Resource] = []
var _anims_by_key: Dictionary = {}


## 清空旧索引，再将已登记动画按组合键存入查询表；加载或修改登记后调用。
func rebuild_indexes() -> void:
	_anims_by_key.clear()
	for anim: FighterApprAnimDefinition in anims:
		_anims_by_key[anim.get_asset_key()] = anim


## 按部件ID和动作ID直接取得动画资源，不遍历部件列表。
func get_anim(part: StringName, action: StringName) -> FighterApprAnimDefinition:
	return _anims_by_key[StringName(String(part) + String(action))]
