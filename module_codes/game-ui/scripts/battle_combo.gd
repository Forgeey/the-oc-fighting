class_name GuiBattleCombo
extends Control

const POP_DURATION: float = 0.14
const FADE_DURATION: float = 0.20
const POP_SCALE: float = 1.08

@export var mirrored: bool = false

var hits: int = 0
var damage: int = 0
var _feedback_tween: Tween

@onready var _content: VBoxContainer = %ComboContent
@onready var _count_row: HBoxContainer = %CountRow
@onready var _damage_row: HBoxContainer = %DamageRow
@onready var _count_text: Label = %ComboCount
@onready var _damage_text: Label = %ComboDamage


func _ready() -> void:
	var alignment := BoxContainer.ALIGNMENT_END if mirrored else BoxContainer.ALIGNMENT_BEGIN
	_count_row.alignment = alignment
	_damage_row.alignment = alignment
	_content.resized.connect(_sync_pivot)
	visibility_changed.connect(_on_visibility_changed)
	_sync_pivot()
	reset_combo()


func show_combo(hit_count: int, total_damage: int) -> void:
	if not is_visible_in_tree():
		return
	if hit_count < 2 or total_damage <= 0:
		reset_combo()
		return
	_stop_tween()
	hits = hit_count
	damage = total_damage
	_count_text.text = str(hits)
	_damage_text.text = str(damage)
	_content.show()
	_content.modulate.a = 1.0
	_content.scale = Vector2.ONE * POP_SCALE
	_feedback_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_feedback_tween.tween_property(_content, "scale", Vector2.ONE, POP_DURATION)


func finish_combo() -> void:
	if not is_visible_in_tree():
		reset_combo()
		return
	if not _content.visible:
		return
	_stop_tween()
	_content.scale = Vector2.ONE
	_feedback_tween = create_tween()
	_feedback_tween.tween_property(_content, "modulate:a", 0.0, FADE_DURATION)
	_feedback_tween.tween_callback(_clear_display)


func reset_combo() -> void:
	_stop_tween()
	_clear_display()


func _clear_display() -> void:
	_feedback_tween = null
	hits = 0
	damage = 0
	_content.hide()
	_content.modulate.a = 1.0
	_content.scale = Vector2.ONE
	_count_text.text = ""
	_damage_text.text = ""


func _stop_tween() -> void:
	if _feedback_tween != null:
		_feedback_tween.kill()
		_feedback_tween = null


func _sync_pivot() -> void:
	_content.pivot_offset = Vector2(_content.size.x if mirrored else 0.0, _content.size.y * 0.5)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		reset_combo()


func _exit_tree() -> void:
	_stop_tween()
