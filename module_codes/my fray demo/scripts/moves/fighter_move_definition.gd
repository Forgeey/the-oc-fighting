class_name FighterMoveDefinition
extends Resource
## 保存招式配置与单一执行入口，不保存本次执行进度。

## 用八位数字字符串标识招式：两位大类、两位小类、四位流水号。
@export var move_id: StringName
## 保存面向玩家的招式名称，不参与装备、输入匹配或转换判断。
@export var move_name: String = ""
## 定义发动本招的输入指令。
@export var command: FighterCommandDefinition

## 单段引用 FighterStateDefinition，多段引用 FighterCompoundStateDefinition。
## 直接引用状态库中的同一份静态资源；运行对象由 Builder 创建，叶子归属由 parent_state_id 决定。
## 各招式独占执行状态；复合状态成员不再作为其他招式的执行入口，也不属于基础选择。
@export_custom(PROPERTY_HINT_RESOURCE_TYPE, "FighterStateDefinition,FighterCompoundStateDefinition")
var state: Resource
## 声明战斗中发动本招时检查的公共条件，不用于解锁或递归装配。
@export var prereqs: PackedStringArray
