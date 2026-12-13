class_name GuiNavigationPage
extends Control

signal demo_requested(demo_id: String)

@onready var settings_button: Button = %SettingsDemoButton


func _ready() -> void:
	settings_button.pressed.connect(func() -> void: demo_requested.emit("settings"))
