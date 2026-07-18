extends Control
## Animated reveal card that slides up after a correct point — shows fallacy name, plain-English explanation, and "tell"

signal dismissed

@onready var name_label = $Panel/MarginContainer/VBoxContainer/NameLabel
@onready var plain_label = $Panel/MarginContainer/VBoxContainer/PlainLabel
@onready var tell_label = $Panel/MarginContainer/VBoxContainer/TellLabel
@onready var streak_label = $Panel/MarginContainer/VBoxContainer/StreakLabel
@onready var continue_btn = $Panel/MarginContainer/VBoxContainer/ContinueBtn
@onready var panel = $Panel

var is_dismissing := false


func _ready() -> void:
	visible = false
	continue_btn.pressed.connect(_on_dismiss)


func show_reveal(name_str: String, reveal_data: Dictionary, streak: int) -> void:
	is_dismissing = false
	continue_btn.disabled = false
	name_label.text = name_str.to_upper()
	plain_label.text = str(reveal_data.get("plain", ""))
	tell_label.text = str(reveal_data.get("tell", ""))
	
	if streak > 1:
		streak_label.text = "STREAK x%d" % streak
		streak_label.visible = true
	else:
		streak_label.visible = false
	
	visible = true
	modulate.a = 0.0
	panel.position.y = 100
	if GameState.settings.reduced_motion:
		modulate.a = 1.0
		panel.position.y = 0
		continue_btn.grab_focus()
		return
	
	# Spring tween — slide up with overshoot
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	tween.tween_property(panel, "position:y", 0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	continue_btn.grab_focus()


func _on_dismiss() -> void:
	if is_dismissing:
		return
	is_dismissing = true
	continue_btn.disabled = true
	if GameState.settings.reduced_motion:
		_emit_dismissed()
		return
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_property(panel, "position:y", -50, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.finished.connect(_emit_dismissed)


func _emit_dismissed() -> void:
	visible = false
	dismissed.emit()
