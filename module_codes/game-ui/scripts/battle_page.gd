class_name GuiBattlePage
extends Control

const MAX_HEALTH: int = 1000
const MIN_HIT_DAMAGE: int = 10
const MAX_HIT_DAMAGE: int = 60
const MAX_ENERGY: int = 3
const ROUND_SECONDS: int = 99
const HIT_SHAKE_DURATION: float = 0.12
const HIT_SHAKE_OFFSETS: Array[float] = [3.0, -2.0, 1.5, -1.0, 0.5, 0.0]
const COMBO_WINDOW: float = 1.0
const DEMO_ACTIONS: Array[StringName] = [
	&"battle_hit_1p", &"battle_hit_2p", &"battle_super_1p", &"battle_super_2p", &"battle_reset",
]
const DEMO_KEYS: Dictionary = {
	KEY_A: &"battle_hit_1p",
	KEY_D: &"battle_hit_2p",
	KEY_F: &"battle_super_1p",
	KEY_G: &"battle_super_2p",
	KEY_R: &"battle_reset",
}

@export var use_background_mask: bool = true

signal exit_requested
signal state_changed
signal combo_updated(attacker: int, hits: int, damage: int)
signal combo_ended(attacker: int)

var health: Array[int] = [MAX_HEALTH, MAX_HEALTH]
var energy: Array[int] = [MAX_ENERGY, MAX_ENERGY]
var round_wins: Array[int] = [0, 0]
var time_left: int = ROUND_SECONDS
var round_over: bool = false
var combo_attacker: int = -1
var combo_hits: int = 0
var combo_damage: int = 0
var _combo_time_left: float = 0.0
var _elapsed: float = 0.0
var _announcement_tween: Tween
var _damage_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _health_shake_tweens: Array[Tween] = [null, null]

@onready var _health_gauges: Array[GuiBattleGauge] = [%Health1P, %Health2P]
@onready var _health_huds: Array[Control] = [%HealthHUD1P, %HealthHUD2P]
@onready var _energy_gauges: Array[GuiBattleGauge] = [%Energy1P, %Energy2P]
@onready var _health_labels: Array[Label] = [%HealthText1P, %HealthText2P]
@onready var _energy_labels: Array[Label] = [%EnergyText1P, %EnergyText2P]
@onready var _round_markers: Array[HBoxContainer] = [%Rounds1P, %Rounds2P]
@onready var _timer: Label = %RoundTimer
@onready var _announcement: PanelContainer = %Announcement
@onready var _announcement_text: Label = %AnnouncementText
@onready var _combo_displays: Array[GuiBattleCombo] = [%Combo1P, %Combo2P]


func _ready() -> void:
	_damage_rng.randomize()
	combo_updated.connect(_on_combo_updated)
	combo_ended.connect(_on_combo_ended)
	for hud: Control in _health_huds:
		hud.minimum_size_changed.connect(_sync_health_hud_size.bind(hud))
		_sync_health_hud_size(hud)
	visibility_changed.connect(_on_visibility_changed)
	set_process(false)
	_refresh_hud(false)
	if is_visible_in_tree():
		begin()


func begin() -> void:
	reset_demo()
	set_process(true)
	grab_focus()


func reset_demo() -> void:
	_stop_effects()
	health = [MAX_HEALTH, MAX_HEALTH]
	energy = [MAX_ENERGY, MAX_ENERGY]
	round_wins = [0, 0]
	time_left = ROUND_SECONDS
	_elapsed = 0.0
	round_over = false
	_refresh_hud(false)
	state_changed.emit()


func perform_action(action: StringName) -> void:
	if not is_visible_in_tree():
		return
	match action:
		&"ui_cancel":
			exit_requested.emit()
		&"battle_reset":
			reset_demo()
		&"battle_hit_1p":
			_take_hit(0)
		&"battle_hit_2p":
			_take_hit(1)
		&"battle_super_1p":
			_use_super(0)
		&"battle_super_2p":
			_use_super(1)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if DEMO_KEYS.has(code):
		get_viewport().set_input_as_handled()
		perform_action(DEMO_KEYS[code])


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		exit_requested.emit()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if combo_attacker >= 0:
		_combo_time_left = maxf(0.0, _combo_time_left - delta)
		if is_zero_approx(_combo_time_left):
			_end_combo()
	if round_over:
		return
	_elapsed += delta
	var remaining := maxi(0, ROUND_SECONDS - int(_elapsed))
	if remaining == time_left:
		return
	time_left = remaining
	_timer.text = str(time_left)
	if time_left == 0:
		var winner := -1
		if health[0] != health[1]:
			winner = 0 if health[0] > health[1] else 1
		_finish_round(winner, "时间到")


func _take_hit(player: int) -> void:
	if round_over:
		return
	var previous := health[player]
	var damage := _damage_rng.randi_range(MIN_HIT_DAMAGE, MAX_HIT_DAMAGE)
	health[player] = maxi(0, health[player] - damage)
	_health_gauges[player].set_ratio(float(health[player]) / MAX_HEALTH)
	_health_labels[player].text = "%d / %d" % [health[player], MAX_HEALTH]
	if health[player] < previous:
		_shake_health_hud(player)
		_register_combo_hit(1 - player, previous - health[player])
	if health[player] == 0:
		_finish_round(1 - player, "K.O.")
	else:
		state_changed.emit()


func _register_combo_hit(attacker: int, damage: int) -> void:
	if combo_attacker != attacker:
		_end_combo()
		combo_attacker = attacker
	combo_hits += 1
	combo_damage += damage
	_combo_time_left = COMBO_WINDOW
	combo_updated.emit(combo_attacker, combo_hits, combo_damage)


func _end_combo() -> void:
	if combo_attacker < 0:
		return
	var attacker := combo_attacker
	_clear_combo_state()
	combo_ended.emit(attacker)


func _clear_combo_state() -> void:
	combo_attacker = -1
	combo_hits = 0
	combo_damage = 0
	_combo_time_left = 0.0


func _on_combo_updated(attacker: int, hits: int, damage: int) -> void:
	_combo_displays[attacker].show_combo(hits, damage)


func _on_combo_ended(attacker: int) -> void:
	_combo_displays[attacker].finish_combo()


func _use_super(player: int) -> void:
	if round_over:
		return
	if energy[player] == 0:
		_show_announcement("%dP 能量不足" % (player + 1))
		return
	energy[player] -= 1
	_energy_gauges[player].set_ratio(float(energy[player]) / MAX_ENERGY)
	_energy_gauges[player].flash()
	_energy_labels[player].text = str(energy[player])
	_show_announcement("%dP 大招" % (player + 1))
	state_changed.emit()


func _finish_round(winner: int, message: String) -> void:
	round_over = true
	if winner >= 0:
		round_wins[winner] += 1
		message += "\n%dP 胜" % (winner + 1)
	else:
		message += "\n平局"
	_refresh_round_markers()
	_show_announcement(message, true)
	state_changed.emit()


func _refresh_hud(animated: bool) -> void:
	for player: int in range(2):
		_health_gauges[player].set_ratio(float(health[player]) / MAX_HEALTH, animated)
		_energy_gauges[player].set_ratio(float(energy[player]) / MAX_ENERGY, animated)
		_health_labels[player].text = "%d / %d" % [health[player], MAX_HEALTH]
		_energy_labels[player].text = str(energy[player])
	_timer.text = str(time_left)
	_refresh_round_markers()


func _refresh_round_markers() -> void:
	for player: int in range(2):
		for index: int in range(_round_markers[player].get_child_count()):
			var marker := _round_markers[player].get_child(index) as Label
			marker.modulate.a = 1.0 if index < round_wins[player] else 0.25


func _sync_health_hud_size(hud: Control) -> void:
	var slot := hud.get_parent() as Control
	slot.custom_minimum_size = hud.get_combined_minimum_size()


func _shake_health_hud(player: int) -> void:
	if _health_shake_tweens[player] != null:
		_health_shake_tweens[player].kill()
	var hud := _health_huds[player]
	hud.position.x = 0.0
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_health_shake_tweens[player] = tween
	for offset: float in HIT_SHAKE_OFFSETS:
		tween.tween_property(hud, "position:x", offset, HIT_SHAKE_DURATION / HIT_SHAKE_OFFSETS.size())


func _show_announcement(text: String, persistent: bool = false) -> void:
	if _announcement_tween != null:
		_announcement_tween.kill()
	_announcement_text.text = text
	_announcement_text.add_theme_font_size_override("font_size", 52 if persistent else 36)
	_announcement.show()
	_announcement.modulate.a = 0.0
	_announcement_tween = create_tween()
	_announcement_tween.tween_property(_announcement, "modulate:a", 1.0, 0.08)
	if not persistent:
		_announcement_tween.tween_interval(0.65)
		_announcement_tween.tween_property(_announcement, "modulate:a", 0.0, 0.18)
		_announcement_tween.tween_callback(_announcement.hide)


func _stop_effects() -> void:
	_clear_combo_state()
	for display: GuiBattleCombo in _combo_displays:
		display.reset_combo()
	if _announcement_tween != null:
		_announcement_tween.kill()
		_announcement_tween = null
	_announcement.hide()
	for player: int in range(_health_huds.size()):
		if _health_shake_tweens[player] != null:
			_health_shake_tweens[player].kill()
			_health_shake_tweens[player] = null
		_health_huds[player].position.x = 0.0
	for gauge: GuiBattleGauge in _health_gauges + _energy_gauges:
		gauge.stop_animation()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		set_process(false)
		_stop_effects()
		if has_focus():
			get_viewport().gui_release_focus()


func _exit_tree() -> void:
	if _announcement_tween != null:
		_announcement_tween.kill()
	for tween: Tween in _health_shake_tweens:
		if tween != null:
			tween.kill()
