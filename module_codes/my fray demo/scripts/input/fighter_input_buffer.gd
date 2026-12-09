class_name FighterInputBuffer
extends FrayInputBuffer
## 当前角色的已识别指令缓冲；动作状态提供接收区间和帧数。
## 调用方负责取消边筛选、输入顺序和动作帧数；执行条件交给状态机检查。

var _command_window: Vector2i = Vector2i.ZERO
var _pending_commands: Array[StringName] = []


## 开始本次动作的接收区间 [x,y)，第 y 帧取出；同时丢弃上次记录。
func start_command_window(window: Vector2i) -> void:
	_command_window = window
	_pending_commands.clear()


## 按接收顺序保存窗口内的非空候选命令。
func buffer_command(command: StringName, action_frame: int) -> bool:
	if command.is_empty() \
			or action_frame < _command_window.x or action_frame >= _command_window.y:
		return false
	_pending_commands.append(command)
	return true


## 上界帧取出一次；提前查询保留记录，错过上界则丢弃，不补发。
func consume_buffered_commands(action_frame: int) -> Array[StringName]:
	if action_frame < _command_window.y:
		return []
	var commands: Array[StringName] = []
	if action_frame == _command_window.y:
		commands = _pending_commands.duplicate()
	clear_command_window()
	return commands


## 动作退出、失焦或设备改变时由调用方关闭窗口并清除记录。
func clear_command_window() -> void:
	_command_window = Vector2i.ZERO
	_pending_commands.clear()


## 保留父类清理行为，同时清除新增的指令缓冲。
func clear_buffer() -> void:
	super()
	clear_command_window()
