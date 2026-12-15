@tool
class_name GuiTheme
extends Theme

const TEXT := Color(0.92, 0.92, 0.92, 1.0)
const MUTED := Color(0.72, 0.72, 0.72, 1.0)


func _init() -> void:
	var font := SystemFont.new()
	font.font_names = PackedStringArray([
		"Noto Sans CJK SC", "Noto Sans SC", "Microsoft YaHei",
		"PingFang SC", "Droid Sans Fallback", "sans-serif",
	])
	default_font = font
	default_font_size = 17
	set_color("font_color", "Label", TEXT)
	set_color("font_shadow_color", "Label", Color.TRANSPARENT)
	set_constant("separation", "VBoxContainer", 12)
	set_constant("separation", "HBoxContainer", 16)

	var normal := _box(0.74)
	var hover := _box(0.82)
	var pressed := _box(0.92)
	var disabled := _box(0.76)
	var focus := _box(0.18, Vector2.ZERO)
	for type_name: String in ["Button", "OptionButton", "MenuButton"]:
		set_stylebox("normal", type_name, normal)
		set_stylebox("hover", type_name, hover)
		set_stylebox("pressed", type_name, pressed)
		set_stylebox("hover_pressed", type_name, pressed)
		set_stylebox("disabled", type_name, disabled)
		set_stylebox("focus", type_name, focus)
		set_color("font_color", type_name, TEXT)
		set_color("font_hover_color", type_name, Color.WHITE)
		set_color("font_pressed_color", type_name, Color.WHITE)
		set_color("font_focus_color", type_name, Color.WHITE)
		set_color("font_disabled_color", type_name, Color(0.68, 0.68, 0.68, 1.0))

	set_type_variation("PrimaryButton", "Button")
	set_stylebox("normal", "PrimaryButton", _box(0.80))
	set_type_variation("NavigationButton", "Button")
	set_font_size("font_size", "NavigationButton", 32)
	set_type_variation("TransparentButton", "Button")
	for style_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		set_stylebox(style_name, "TransparentButton", _box(0.0))
	set_type_variation("InputHintButton", "Button")
	set_font_size("font_size", "InputHintButton", 13)
	for style_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		set_stylebox(style_name, "InputHintButton", _box(0.0, Vector2(4, 2)))
	set_type_variation("CategoryButton", "Button")
	var activated := _box(0.44)
	set_stylebox("pressed", "CategoryButton", activated)
	set_stylebox("hover_pressed", "CategoryButton", activated)
	set_color("font_color", "CategoryButton", MUTED)
	set_color("font_pressed_color", "CategoryButton", Color.WHITE)
	set_type_variation("SwitchButton", "Button")
	set_stylebox("pressed", "SwitchButton", activated)
	set_stylebox("hover_pressed", "SwitchButton", activated)
	set_stylebox("switch_on", "SwitchButton", _box(0.86, Vector2.ZERO))
	set_stylebox("switch_off", "SwitchButton", _box(0.42, Vector2.ZERO))
	set_color("switch_thumb_on", "SwitchButton", Color.WHITE)
	set_color("switch_thumb_off", "SwitchButton", MUTED)
	set_color("switch_thumb_disabled", "SwitchButton", Color(0.46, 0.46, 0.46, 1.0))
	set_constant("switch_width", "SwitchButton", 60)
	set_constant("switch_height", "SwitchButton", 28)
	set_constant("switch_inset", "SwitchButton", 4)

	var panel := _box(0.66, Vector2.ZERO)
	set_stylebox("panel", "PanelContainer", panel)
	set_stylebox("panel", "Panel", panel)
	set_type_variation("TransparentPanel", "PanelContainer")
	set_stylebox("panel", "TransparentPanel", _box(0.0, Vector2.ZERO))
	set_type_variation("SettingRowPanel", "PanelContainer")
	set_stylebox("panel", "SettingRowPanel", _box(0.24, Vector2(16, 10)))
	set_type_variation("DescriptionPanel", "PanelContainer")
	set_stylebox("panel", "DescriptionPanel", _box(0.48, Vector2(20, 20)))
	set_type_variation("InputHintPanel", "PanelContainer")
	set_stylebox("panel", "InputHintPanel", _box(0.72, Vector2(12, 8)))
	set_type_variation("ModalPanel", "PanelContainer")
	set_stylebox("panel", "ModalPanel", _box(0.92, Vector2.ZERO))
	set_color("mask_color", "GuiModal", Color(0.0, 0.0, 0.0, 0.32))
	set_type_variation("BattleHUDPanel", "PanelContainer")
	set_stylebox("panel", "BattleHUDPanel", _box(0.72, Vector2(12, 6)))
	set_type_variation("BattleAnnouncementPanel", "PanelContainer")
	set_stylebox("panel", "BattleAnnouncementPanel", _box(0.72, Vector2(24, 16)))
	set_type_variation("BattleComboCount", "Label")
	set_font_size("font_size", "BattleComboCount", 48)
	var combo_font: Font = load("res://assets/ui/fonts/battle_uppercase.fnt")
	set_type_variation("BattleComboWord", "Label")
	set_font("font", "BattleComboWord", combo_font)
	set_font_size("font_size", "BattleComboWord", 32)
	set_type_variation("BattleComboDamage", "Label")
	set_font("font", "BattleComboDamage", combo_font)
	set_font_size("font_size", "BattleComboDamage", 16)
	set_color("font_color", "BattleComboDamage", MUTED)
	set_type_variation("BattleComboValue", "Label")
	set_font_size("font_size", "BattleComboValue", 20)
	set_color("font_color", "BattleComboValue", MUTED)
	set_stylebox("track", "BattleGauge", _box(0.80, Vector2.ZERO))
	set_color("fill_color", "BattleGauge", TEXT)
	set_color("trail_color", "BattleGauge", Color(0.62, 0.62, 0.62, 0.76))
	set_color("loss_color", "BattleGauge", Color(1.0, 0.16, 0.16, 1.0))
	set_color("low_health_color", "BattleGauge", Color(1.0, 0.16, 0.16, 1.0))
	set_color("flash_color", "BattleGauge", Color(1.0, 1.0, 1.0, 0.24))

	set_icon("arrow", "OptionButton", load("res://assets/ui/godot/dropdown.png"))
	set_constant("arrow_margin", "OptionButton", 14)
	set_constant("h_separation", "OptionButton", 14)
	set_stylebox("panel", "PopupMenu", _box(0.94))
	set_stylebox("hover", "PopupMenu", _box(0.92, Vector2.ZERO))
	set_stylebox("separator", "PopupMenu", StyleBoxEmpty.new())
	set_color("font_color", "PopupMenu", MUTED)
	set_color("font_hover_color", "PopupMenu", Color.WHITE)
	set_constant("h_separation", "PopupMenu", 10)
	set_constant("v_separation", "PopupMenu", 12)
	set_font_size("font_size", "PopupMenu", 17)
	var selected_marker: Texture2D = load("res://assets/ui/godot/arrow_right.png")
	set_icon("radio_checked", "PopupMenu", selected_marker)
	set_icon("radio_checked_disabled", "PopupMenu", selected_marker)
	for icon_name: String in [
		"radio_unchecked", "radio_unchecked_disabled", "checked", "unchecked",
		"checked_disabled", "unchecked_disabled",
	]:
		set_icon(icon_name, "PopupMenu", ImageTexture.new())

	set_stylebox("slider", "HSlider", _box(0.45, Vector2(0, 3)))
	var slider_fill := _box(0.88, Vector2(0, 3))
	set_stylebox("grabber_area", "HSlider", slider_fill)
	set_stylebox("grabber_area_highlight", "HSlider", slider_fill)
	var grabber: Texture2D = load("res://assets/ui/godot/slider_grabber.png")
	set_icon("grabber", "HSlider", grabber)
	set_icon("grabber_highlight", "HSlider", load("res://assets/ui/godot/slider_grabber_highlight.png"))
	set_icon("grabber_disabled", "HSlider", grabber)
	set_stylebox("focus", "HSlider", focus)

	var scroll_track := _box(0.30, Vector2(4, 0))
	var scroll_grabber := _box(0.88, Vector2(4, 0))
	for type_name: String in ["VScrollBar", "HScrollBar"]:
		set_stylebox("scroll", type_name, scroll_track)
		set_stylebox("scroll_focus", type_name, scroll_track)
		set_stylebox("grabber", type_name, scroll_grabber)
		set_stylebox("grabber_highlight", type_name, _box(0.96, Vector2(4, 0)))
		set_stylebox("grabber_pressed", type_name, scroll_grabber)
		for icon_name: String in [
			"increment", "decrement", "increment_highlight",
			"decrement_highlight", "increment_pressed", "decrement_pressed",
		]:
			set_icon(icon_name, type_name, ImageTexture.new())
	set_stylebox("panel", "TooltipPanel", _box(0.94))
	set_color("font_color", "TooltipLabel", TEXT)


func _box(opacity: float, padding: Vector2 = Vector2(16, 10)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.0, 0.0, 0.0, opacity)
	box.set_border_width_all(0)
	box.set_corner_radius_all(0)
	box.shadow_size = 0
	box.anti_aliasing = false
	box.content_margin_left = padding.x
	box.content_margin_right = padding.x
	box.content_margin_top = padding.y
	box.content_margin_bottom = padding.y
	return box
