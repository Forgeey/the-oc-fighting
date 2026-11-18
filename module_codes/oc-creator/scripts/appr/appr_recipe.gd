class_name FighterApprRecipe
extends Resource
## 单个角色当前完整外观配方：角色名字、部件选择、玩家配色与未来CM。
## 不包含动画素材／播放进度、招式或战斗装配；当前不执行玩家磁盘保存。

## 制作的角色名字，可重名，不参与素材查询或唯一身份。
@export var character_name: String
## 玩家选择的各个部件的及其配色列表
@export var selected_appr_part_ids: Dictionary = {}
@export var appr_part_colors: Dictionary = {}
## 当前为空：20x20未定案，本里程碑不启用玩家标志或逆向映射。
@export var cm: Dictionary = {}


## 复制玩家草稿字典，避免两角色或预设间共享可变配色；不复制内容库。
func make_draft() -> FighterApprRecipe:
	var result := FighterApprRecipe.new()
	result.character_name = character_name
	result.selected_appr_part_ids = selected_appr_part_ids.duplicate(true)
	result.appr_part_colors = appr_part_colors.duplicate(true)
	result.cm = cm.duplicate(true)
	return result


## 返回仅外观的独立数据副本；不进行文件读写或加载任意资源路径。
func to_dictionary() -> Dictionary:
	return {
		"character_name": character_name,
		"selected_appr_part_ids": selected_appr_part_ids.duplicate(true),
		"appr_part_colors": appr_part_colors.duplicate(true),
		"cm": null if cm.is_empty() else cm.duplicate(true),
	}
