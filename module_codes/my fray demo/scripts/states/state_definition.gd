class_name FighterStateDefinition
extends Resource
## 保存角色状态的静态定义。

## 状态库内唯一且稳定的十位数字字符串，保留前导零；招式状态为八位 move_id 加两位序号。
@export var state_id: StringName
## 状态库内全局唯一的运行名称，不包含层级路径；用于状态注册、初始入口与转换端点，基础选择使用 state_id。
@export var state_name: StringName
## 唯一父复合状态的稳定 ID；空值表示根，TC 成员只放到所属复合状态下。
@export var parent_state_id: StringName = &""

## 状态挂载的可无参创建的 FighterState 执行脚本。
@export var state_script: Script

## 必填的状态动画语义；每次进入状态都播放，未制作时配置有效占位动画。
@export var animation_key: StringName

## 本状态必填的完整判定姿态；默认启用掩码必须非零。
@export var hit_state_definition: FighterHitStateDefinition

## 动作总帧数；0 表示不按时间限制状态，保持普通移动状态的转换行为。
@export_range(0, 600) var total_frames: int = 0
## 取消指令接收区间 [x,y)，第 y 帧按序提交候选；空区间禁止取消。
@export var cancel_window: Vector2i = Vector2i.ZERO
## 施放状态按各定义的生成帧实例化投射物；不发射的状态留空。
@export var projectile_spawns: Array[FighterProjectileDefinition] = []
