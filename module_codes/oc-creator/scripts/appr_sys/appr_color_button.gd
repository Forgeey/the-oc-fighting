extends ColorPickerButton
## 左侧方形色块搭配右侧只读Hex值，保留弹窗Hex／RGB输入，不显示悬停提示。

var hex_input: LineEdit
var hex_label: Label

## 初始化选色器、连接信号和设置初始显示
## 保留色板、色相条和RGB数值，使用仅接受六位色号的Hex框替代原生名称输入。
func _ready() -> void:
	# 缩小按钮内边距，让原生颜色预览呈方形而不是长条。
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := get_theme_stylebox(style_name).duplicate() as StyleBox
		box.set_content_margin_all(4)
		add_theme_stylebox_override(style_name, box)
	edit_alpha = false
	edit_intensity = false
	get_picker().hex_visible = false
	get_picker().sliders_visible = true
	get_picker().color_modes_visible = false
	get_picker().sampler_visible = false
	get_picker().presets_visible = false
	_build_hex_input()
	_style_popup()
	_remove_picker_tooltips(get_picker())
	color_changed.connect(_on_color_changed)
	_sync_color_values()


## 替换原生Hex／颜色名称混合输入，不改动原生RGB控件，也不操作其内部节点。
func _build_hex_input() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	get_picker().add_child(row)
	var label := Label.new()
	label.text = "Hex"
	row.add_child(label)
	var prefix := Label.new()
	prefix.text = "#"
	row.add_child(prefix)
	hex_input = LineEdit.new()
	hex_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hex_input.text_submitted.connect(_on_hex_submitted)
	hex_input.focus_exited.connect(_apply_hex_input)
	row.add_child(hex_input)


## 按回车应用Hex色号；不解释颜色名称或表达式。
func _on_hex_submitted(_text: String) -> void:
	_apply_hex_input()


## 解析六位 Hex、应用颜色。
func _apply_hex_input() -> void:
	var value := hex_input.text.strip_edges().trim_prefix("#")
	if value.length() == 6 and value.is_valid_hex_number(false):
		var selected := Color("#" + value)
		if selected != color:
			color = selected
			color_changed.emit(color)
	hex_input.text = color.to_html(false).to_upper()


## 为原生调色弹窗提供不透明的浅色底，避免后方部件文字透出而影响读色。
func _style_popup() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("f5f8ee")
	box.set_content_margin_all(12)
	box.set_corner_radius_all(6)
	box.set_border_width_all(1)
	box.border_color = Color("87937d")
	var popup_theme := Theme.new()
	popup_theme.set_stylebox("panel", "PopupPanel", box)
	get_popup().theme = popup_theme


## 原生按钮更新色块；同时同步旁边的Hex值和弹窗输入框，不重建控件。
func _on_color_changed(value: Color) -> void:
	color = Color("#" + value.to_html(false))
	_sync_color_values()


## 外侧默认显示带#的小写Hex；弹窗保留可编辑六位色号，二者来自同一个颜色值。
func _sync_color_values() -> void:
	hex_label.text = "#" + color.to_html(false)
	hex_input.text = color.to_html(false).to_upper()


## 清空原生选色器内置提示，RGB／Hex和所有选色控件仍正常使用。
func _remove_picker_tooltips(node: Node) -> void:
	if node is Control:
		node.tooltip_text = ""
	for child: Node in node.get_children():
		_remove_picker_tooltips(child)
