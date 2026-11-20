class_name FighterApprPartDefinition
extends Resource
## 完整part_id已包含款式和花纹；本资源保存部件的只读默认数据。

@export var slot_id: StringName
@export var part_id: StringName
@export var display_name: String
## 可编辑的素材源色 -> 默认目标色，均为#RRGGBB；默认目标色与源色相同。
## 玩家配方复制此字典后修改值，键保持不变；黑描边、眼白等固定色不登记。
## 首个键约定为主色；身体部位未单独设置时，该源色使用身体主色。
## 同一部件所有动作／帧共用源色含义；不再定义区域、角色或阴影倍率。
@export var color_mappings: Dictionary = {}
