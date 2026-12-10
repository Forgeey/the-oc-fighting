class_name FighterStateLibrary
extends Resource
## 共享状态资源登记库；Move.state 与复合状态成员必须引用库中同一份资源，不使用同 ID 副本替代。

## 内容作者保证叶子与复合状态之间 ID/运行名称唯一且 ID 非空；不做定义预检，资源按只读使用。
@export var states: Array[FighterStateDefinition] = []

## 根下的组合技／投掷等复合状态；只有招式直接引用的复合状态才装配，定义持有成员与内部边。
@export var compound_states: Array[FighterCompoundStateDefinition] = []
