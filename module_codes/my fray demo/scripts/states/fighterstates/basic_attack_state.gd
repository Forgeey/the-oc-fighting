class_name BasicAttackState
extends FighterState
## 按统一动作帧数更新各攻击框的起止窗口。

var attack_attributes: Dictionary[int, FighterHitboxAttribute] = {}
var _pose: FrayHitState2D
var _base_mask: int


func _enter_impl(args: Dictionary) -> void:
	super(args)  # 先选中本状态姿态，不能读取上一个状态的 current pose。
	_pose = hit_state_manager.get_current_state_obj()
	attack_attributes.clear()
	_base_mask = state_definition.hit_state_definition.default_active_hitboxes
	var boxes := _pose.get_hitboxes()
	for index in boxes.size():
		if boxes[index].attribute is FighterHitboxAttribute and boxes[index].attribute.kind == FighterHitboxAttribute.Kind.ATTACK:
			attack_attributes[index] = boxes[index].attribute
			_base_mask &= ~(1 << index)
	_apply_frame()


func _apply_frame() -> void:
	var mask := _base_mask
	for index in attack_attributes:
		if elapsed_frames < state_definition.total_frames and attack_attributes[index].is_active_at(elapsed_frames):
			mask |= 1 << index
	# 不重复设置掩码，以免每帧重新 activate。Hurt／Push 保持默认启用。
	if mask != _pose.active_hitboxes:
		_pose.active_hitboxes = mask
