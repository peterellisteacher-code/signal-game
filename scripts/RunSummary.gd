extends Control
## Summary screen — celebrates discoveries and names a useful next lens without grading the learner.

signal play_again_requested
signal title_return_requested

@onready var title_label: Label = $Panel3/VBox3/TitleLabel
@onready var stats_label: Label = $Panel3/VBox3/StatsLabel
@onready var calibration_label: Label = $Panel3/VBox3/CalibrationLabel
@onready var gallery_label: Label = $Panel3/VBox3/GalleryLabel
@onready var play_again_btn: Button = $Panel3/VBox3/PlayAgainBtn
@onready var title_return_btn: Button = $Panel3/VBox3/TitleReturnBtn


func _ready() -> void:
	visible = false
	play_again_btn.pressed.connect(_on_play_again)
	title_return_btn.pressed.connect(_on_title_return)


func update_results(clarity: int, total: int, best_streak: int, nudges: int, fallacies: Dictionary, biases: Dictionary) -> void:
	title_label.text = "ALL ARGUMENTS RESOLVED" if clarity >= total else "EXERCISE COMPLETE"
	var pct := int(float(clarity) / float(total) * 100.0) if total > 0 else 0
	var verdict_attempts := GameState.verdict_correct + GameState.verdict_incorrect
	stats_label.text = """
Signals restored: %d / %d (%d%%)
Best streak: %d     Lenses used: %d
Verdicts calibrated: %d / %d
Pattern archive: %d argument patterns • %d bias lenses
""" % [clarity, total, pct, best_streak, nudges, GameState.verdict_correct, verdict_attempts, fallacies.size(), biases.size()]

	_calibration_text()
	_archive_text(fallacies, biases)
	visible = true
	if GameState.settings.reduced_motion:
		modulate.a = 1.0
		play_again_btn.grab_focus()
		return
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.4)
	play_again_btn.grab_focus()


func _calibration_text() -> void:
	var lenses: Array = GameState.get_calibration_summary()
	if lenses.is_empty():
		calibration_label.text = "NEXT EXERCISE\nA second run will reveal which argument patterns require further analysis."
		return
	var prompts: Array[String] = []
	for entry in lenses.slice(0, min(2, lenses.size())):
		var pattern := _format_pattern(str(entry.get("category", "")))
		var action := "locating the exact unsupported step" if str(entry.get("focus", "")) == "point" else "deciding whether the reasoning holds or breaks"
		prompts.append("%s: %s" % [pattern, action])
	calibration_label.text = "NEXT EXERCISE\nFocus on these patterns during future exercises to improve your logical analysis: %s." % " • ".join(prompts)


func _archive_text(fallacies: Dictionary, biases: Dictionary) -> void:
	var gallery_text := "PATTERN ARCHIVE\n"
	for name in fallacies:
		gallery_text += "  ◇ " + str(name) + "\n"
	for name in biases:
		gallery_text += "  ⬡ " + str(name) + "\n"
	gallery_label.text = gallery_text


func _format_pattern(category: String) -> String:
	if category.is_empty():
		return "this pattern"
	var words := category.replace("_", " ").split(" ")
	for i in range(words.size()):
		words[i] = words[i].capitalize()
	return " ".join(words)


func _on_play_again() -> void:
	visible = false
	play_again_requested.emit()


func _on_title_return() -> void:
	visible = false
	title_return_requested.emit()
