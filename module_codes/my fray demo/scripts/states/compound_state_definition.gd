class_name FighterCompoundStateDefinition
extends Resource
## 根下复合状态的静态定义；运行时创建原生 FrayCompoundState。

## 与叶子共用唯一编号空间的稳定十位 ID；改运行名称不改 ID。
@export var state_id: StringName
## 唯一运行名称，不与叶子重名；用于运行注册和转换端点。
@export var state_name: StringName
## 本复合状态直接子动作的默认入口名称。
@export var start_state: StringName


## 直接引用状态库中的同一份子状态资源；成员的 parent_state_id 必须等于本定义的 state_id。
@export var states: Array[FighterStateDefinition] = []

## 内部转换；from/to 是本复合状态的直接孩子，条件也只注册在本容器。
@export var transitions: Array[FighterTransitionDefinition] = []
