class_name FighterState
extends FrayState
## 为角色状态提供共用组件引用和动作帧计数。

## 保存构建器绑定的只读状态配置，不在共享资源中记录运行进度。
var state_definition: FighterStateDefinition
var elapsed_frames: int = 0
var fighter: Fighter
var fighter_input: FighterInput
var controller: FrayController
var movement: FighterMovement
var hit_state_manager: FrayHitStateManager2D


## 读取本角色共用组件的引用，子类覆盖时应调用父方法。
func _ready_impl(context: Dictionary) -> void:
	fighter = context["fighter"]
	fighter_input = context["fighter_input"]
	controller = context["controller"]
	movement = context["movement"]
	hit_state_manager = context["hit_state_manager"]


## 直接播放状态定义中的必填动画，不提供空键跳过或备用动画。
func play_state_animation() -> void:
	fighter.play_animation(state_definition.animation_key)


## 每次进入状态都选择其判定姿态并切换到定义的动画。
func _enter_impl(_args: Dictionary) -> void:
	elapsed_frames = 0
	if state_definition.total_frames > 0:
		movement.stop_horizontal()
	fighter.select_hit_state(state_definition.hit_state_definition)
	play_state_animation()


## 默认保持原地地面移动；有限时长动作每个物理步推进一次。
func _physics_process_impl(delta: float) -> void:
	movement.step_grounded(0.0, delta)
	if is_done_processing():
		return
	elapsed_frames += 1
	_apply_frame()


## 第 0 帧由动作子类在完成进入初始化后应用。
func _apply_frame() -> void:
	pass


## total_frames 为 0 时不阻塞转换，与 Fray 普通状态的完成语义一致。
func _is_done_processing_impl() -> bool:
	return elapsed_frames >= state_definition.total_frames


## 退出状态时完全关闭旧姿态，防止中断或重入残留判定。
func _exit_impl() -> void:
	fighter.clear_hit_state()

## 基础移动可转向，具体动作可覆盖权限；本方法不自行寻找对手。
func can_update_facing() -> bool:
	return is_done_processing()
