class_name FighterApprAnimLibrary
extends Resource
## 外观动画的唯一登记来源：完整部件ID在前、动作ID在后；不依赖部件目录。

@export var anims: Array[Resource] = []
var _anims_by_key: Dictionary = {}


## 配置时直接建立组合键索引。
func rebuild_indexes() -> void:
	_anims_by_key.clear()
	for anim: FighterApprAnimDefinition in anims:
		_anims_by_key[anim.get_asset_key()] = anim


## 按外观ID与动作ID直接查找，不遍历部件下的动作数组。
func get_anim(part: StringName, action: StringName) -> FighterApprAnimDefinition:
	return _anims_by_key[StringName(String(part) + String(action))]
