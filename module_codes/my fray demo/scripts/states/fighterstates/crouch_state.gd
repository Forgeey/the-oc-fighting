class_name CrouchState
extends FighterState
## 处理原地下蹲的动画和战斗判定姿态，地图实体碰撞保持场景配置。

## 停止水平移动，父类负责切换蹲姿判定和动画。
func _enter_impl(_args: Dictionary) -> void:
	super(_args)
	movement.stop_horizontal()


## 保持原地下蹲时的重力和地面碰撞。
func _physics_process_impl(delta: float) -> void:
	movement.step_grounded(0.0, delta)
