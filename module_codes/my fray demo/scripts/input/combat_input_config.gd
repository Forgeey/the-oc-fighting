extends RefCounted
## 仅记录第一层 Fray 输入名到物理键的映射，不读写 Godot 的 UI InputMap。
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
