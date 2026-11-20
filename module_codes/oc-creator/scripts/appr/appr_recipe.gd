class_name FighterApprRecipe
extends Resource
## 单个角色当前完整外观配方：角色名字、部件选择、玩家配色与未来CM。
## 不包含动画素材／播放进度、招式或战斗装配；当前不执行玩家磁盘保存。

## 制作的角色名字，可重名，不参与素材查询或唯一身份。
@export var character_name: String
## 两位槽位ID -> 完整部件ID或null，记录角色选了哪些款式。
@export var selected_appr_part_ids: Dictionary = {}
## 各槽位的源色 -> 玩家目标色覆盖；身体部位省略主色键即跟随身体。
## 躯干00首个源色保存全身主色；显式主色键表示独立颜色，即使值恰好相同。
@export var appr_part_colors: Dictionary = {}
## 当前为空：20x20未定案，本里程碑不启用玩家标志或逆向映射。
@export var cm: Dictionary = {}


## 复制角色名字与嵌套字典，生成可独立编辑的外观草稿，不改公共预设。
func make_draft() -> FighterApprRecipe:
	var result := FighterApprRecipe.new()
	result.character_name = character_name
	result.selected_appr_part_ids = selected_appr_part_ids.duplicate(true)
	result.appr_part_colors = appr_part_colors.duplicate(true)
	result.cm = cm.duplicate(true)
	return result


## 返回可独立修改的配方字典；空CM输出null，此处不执行文件读写。
func to_dictionary() -> Dictionary:
	return {
		"character_name": character_name,
		"selected_appr_part_ids": selected_appr_part_ids.duplicate(true),
		"appr_part_colors": appr_part_colors.duplicate(true),
		"cm": null if cm.is_empty() else cm.duplicate(true),
	}
