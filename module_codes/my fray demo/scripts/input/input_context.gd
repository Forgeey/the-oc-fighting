extends Node
## UI 与战斗输入的互斥权限；仅控制输入，不暂停场景或动作计时。
signal mode_changed(mode: Mode)

enum Mode {UI, COMBAT}

## 原型直接进入战斗；菜单打开时显式切到 UI，关闭时切回 COMBAT。
var _mode: Mode = Mode.COMBAT


## 切换游戏的输入模式。
func set_mode(mode: Mode) -> void:
	if _mode == mode:
		return
	_mode = mode
	mode_changed.emit(_mode)


## 判断是否为UI输入模式。
func is_ui_active() -> bool:
	return _mode == Mode.UI

## 判断是否为战斗输入模式。
func is_combat_active() -> bool:
	return _mode == Mode.COMBAT
