extends Node
## Global session state: progress, access settings, and useful calibration signals.

# Run state
var clarity: int = 0
var total_broadcasts: int = 12
var current_broadcast: int = 0
var seen_item_ids: Array[String] = []
var current_streak: int = 0
var best_streak: int = 0
var nudge_count: int = 0
var skipped_content_count: int = 0

# Judgement and diagnosis data. These are deliberately per-run, not a hidden gradebook.
var verdict_correct: int = 0
var verdict_incorrect: int = 0
var point_correct: int = 0
var point_incorrect: int = 0
var fallacy_stats: Dictionary = {}
var last_presented_category: String = ""

# Gallery — patterns discovered in the current run
var gallery_fallacies: Dictionary = {}
var gallery_biases: Dictionary = {}

# Settings
var settings: Dictionary = {
	"reduced_motion": false,
	"text_scale": 1.0,
	"high_contrast": false,
	"sound_enabled": true,
}

# State machine for the main scene
enum GameScreen { TITLE, HOW_TO_PLAY, SETTINGS, SESSION, BIAS_INTERLUDE, SUMMARY }
var current_screen: GameScreen = GameScreen.TITLE

# Bias interlude tracking
var bias_queue: Array = []
var bias_index: int = 0
var broadcasts_between_biases: int = 5
var last_bias_broadcast: int = -1


func reset_run() -> void:
	clarity = 0
	current_broadcast = 0
	seen_item_ids.clear()
	current_streak = 0
	best_streak = 0
	nudge_count = 0
	skipped_content_count = 0
	verdict_correct = 0
	verdict_incorrect = 0
	point_correct = 0
	point_incorrect = 0
	fallacy_stats.clear()
	last_presented_category = ""
	gallery_fallacies.clear()
	gallery_biases.clear()
	bias_queue = ContentDB.get_bias_ids()
	bias_queue.shuffle()
	bias_index = 0
	last_bias_broadcast = -1


func record_verdict(_item_id: String, category: String, correct: bool) -> void:
	var entry := _stats_for(category)
	if correct:
		verdict_correct += 1
		entry["verdict_correct"] += 1
	else:
		verdict_incorrect += 1
		entry["verdict_incorrect"] += 1
	fallacy_stats[category] = entry


func record_point_attempt(category: String, correct: bool) -> void:
	var entry := _stats_for(category)
	if correct:
		point_correct += 1
		entry["point_correct"] += 1
	else:
		point_incorrect += 1
		entry["point_misses"] += 1
	fallacy_stats[category] = entry


func record_correct(item_id: String, fallacy_name: String) -> void:
	if item_id.is_empty() or seen_item_ids.has(item_id) or is_run_complete():
		return
	clarity = mini(clarity + 1, total_broadcasts)
	current_broadcast = mini(current_broadcast + 1, total_broadcasts)
	current_streak += 1
	best_streak = max(best_streak, current_streak)
	seen_item_ids.append(item_id)
	gallery_fallacies[fallacy_name] = true


func record_presented_category(category: String) -> void:
	last_presented_category = category if not category.is_empty() else "unknown"


func record_skipped(item_id: String) -> void:
	if item_id.is_empty() or seen_item_ids.has(item_id):
		return
	seen_item_ids.append(item_id)
	current_broadcast += 1
	current_streak = 0
	skipped_content_count += 1


func record_nudge() -> void:
	nudge_count += 1


func reset_streak() -> void:
	current_streak = 0


func get_verdict_accuracy() -> float:
	var attempts := verdict_correct + verdict_incorrect
	return float(verdict_correct) / float(attempts) if attempts > 0 else 0.0


func get_calibration_summary() -> Array:
	var entries: Array = []
	for category in fallacy_stats:
		if category == "sound_reasoning":
			continue
		var entry: Dictionary = fallacy_stats[category]
		var verdict_attempts: int = int(entry["verdict_correct"]) + int(entry["verdict_incorrect"])
		var point_attempts: int = int(entry["point_correct"]) + int(entry["point_misses"])
		if verdict_attempts == 0 and point_attempts == 0:
			continue
		var verdict_accuracy := float(entry["verdict_correct"]) / float(verdict_attempts) if verdict_attempts > 0 else 1.0
		var point_accuracy := float(entry["point_correct"]) / float(point_attempts) if point_attempts > 0 else 1.0
		var focus := "point"
		var accuracy := point_accuracy
		var attempts := point_attempts
		if point_attempts == 0 or (verdict_attempts > 0 and verdict_accuracy < point_accuracy):
			focus = "verdict"
			accuracy = verdict_accuracy
			attempts = verdict_attempts
		entries.append({
			"category": category,
			"focus": focus,
			"accuracy": accuracy,
			"attempts": attempts,
			"verdict_accuracy": verdict_accuracy,
			"point_accuracy": point_accuracy,
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary): return float(a["accuracy"]) < float(b["accuracy"]))
	return entries


func should_show_bias_interlude() -> bool:
	return clarity > 0 \
		and clarity % broadcasts_between_biases == 0 \
		and clarity != last_bias_broadcast \
		and bias_index < bias_queue.size()


func consume_bias_milestone() -> void:
	last_bias_broadcast = clarity


func get_next_bias() -> Dictionary:
	if bias_index >= bias_queue.size():
		return {}
	var bias_id = bias_queue[bias_index]
	bias_index += 1
	return ContentDB.get_bias_data(bias_id)


func is_run_complete() -> bool:
	return current_broadcast >= total_broadcasts


func get_completion_pct() -> float:
	return float(clarity) / float(total_broadcasts) if total_broadcasts > 0 else 0.0


func _stats_for(category: String) -> Dictionary:
	var key := category if not category.is_empty() else "unknown"
	if not fallacy_stats.has(key):
		fallacy_stats[key] = {
			"verdict_correct": 0,
			"verdict_incorrect": 0,
			"point_correct": 0,
			"point_misses": 0,
		}
	return fallacy_stats[key]
