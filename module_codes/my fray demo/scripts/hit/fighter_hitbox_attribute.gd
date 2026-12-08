@tool
class_name FighterHitboxAttribute
extends FrayHitboxAttribute
## 统一配置框类型、检测关系和调试颜色；攻击类型额外使用只读帧窗口。

enum Kind { HURT, ATTACK, PUSH }

## 指定本逻辑框的用途。
@export var kind: Kind = Kind.HURT
## 仅角色动作的 ATTACK 窗口使用；索引从 0 开始，含起点不含终点。
@export_group("Attack Timing")
@export_range(0, 600) var start_frame: int = 10
@export_range(0, 600) var end_frame: int = 14


## 使用状态传入的当前帧，不在共享 Attribute 内保存进度。
func is_active_at(frame: int) -> bool:
	return kind == Kind.ATTACK and frame >= start_frame and frame < end_frame


## 为判定调试显示用途对应的颜色。
func _get_color_impl() -> Color:
	match kind:
		Kind.HURT:
			return Color(0.15, 0.85, 0.3, 0.4)
		Kind.ATTACK:
			return Color(1.0, 0.2, 0.15, 0.45)
		Kind.PUSH:
			return Color(0.2, 0.45, 1.0, 0.4)
	return Color.TRANSPARENT


## 攻击仅检测受击框，推挤仅检测推挤框，同源过滤继续交给 Fray。
func _allows_detection_of_impl(other: FrayHitboxAttribute) -> bool:
	if not other is FighterHitboxAttribute:
		return false
	return (kind == Kind.ATTACK and other.kind == Kind.HURT
		or kind == Kind.PUSH and other.kind == Kind.PUSH)
