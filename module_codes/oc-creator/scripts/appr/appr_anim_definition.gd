class_name FighterApprAnimDefinition
extends Resource
## 等宽单排横向图集，只保存图片、帧数和逐帧Z值，不保存播放时间。

## 公共播放约定；未来改30fps只修改这一处，不给每份素材单独配置。
const PLAYBACK_FPS: int = 34

@export var part_id: StringName
@export var action_id: StringName
@export var texture: Texture2D
@export var frame_count: int
## 与frame_count等长；索引从0开始，与Sprite2D.frame一致。Z越大越靠前。
@export var frame_z_indices: PackedInt32Array = PackedInt32Array()


## 外观ID在前、动作ID在后；供AnimLibrary直接建索引。
func get_asset_key() -> StringName:
	return StringName(String(part_id) + String(action_id))
