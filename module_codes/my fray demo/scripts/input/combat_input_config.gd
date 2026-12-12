extends RefCounted
## 战斗键位配置。不读写Godot的UI InputMap。
## 每个逻辑输入可绑定多个物理键，任意一个按住即生效。
## 字典的键同时作为注册、事件过滤和等待松键的基础动作列表。
const KEYS := {
	&"left": [KEY_A, KEY_LEFT],
	&"right": [KEY_D, KEY_RIGHT],
	&"up": [KEY_W, KEY_UP],
	&"down": [KEY_S, KEY_DOWN],
	&"L": [KEY_J],
	&"M": [KEY_K],
	&"H": [KEY_L],
	&"guard": [KEY_SEMICOLON],
}


## 把Fray默认的“逻辑按键检测”改成“物理键位检测”。
## 继承Fray输入系统的"单键绑定"。
class PhysicalKeyBind:
	extends FrayInputBindKey

	func _init(physical_key: int = -1) -> void:
		super(physical_key)

	func _is_pressed_impl(_device: int = 0) -> bool:
		return Input.is_physical_key_pressed(key)
