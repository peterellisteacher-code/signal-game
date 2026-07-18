extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func expect(condition: bool, message: String) -> void:
	if condition:
		print("PASS: " + message)
	else:
		failures.append(message)
		print("FAIL: " + message)

func _run() -> void:
	var db = root.get_node("ContentDB")
	var original_broadcasts = db.broadcasts.duplicate(true)
	db.broadcasts = [
		{"id": "known_a", "fallacy": "appeal_to_pity"},
		{"id": "known_b", "fallacy": "appeal_to_pity"},
		{"id": "new_category", "fallacy": "equivocation"},
		{"id": "sound_category", "fallacy": "sound_reasoning"},
	]
	var stats = {
		"appeal_to_pity": {
			"verdict_correct": 1,
			"verdict_incorrect": 2,
			"point_correct": 0,
			"point_misses": 2,
		}
	}
	var selected: Dictionary = db.get_adaptive_broadcast([], stats, "")
	expect(str(selected.get("fallacy", "")) != "appeal_to_pity", "Adaptive selection widens coverage before repeating a practised category")
	stats["equivocation"] = {"verdict_correct": 4, "verdict_incorrect": 0, "point_correct": 3, "point_misses": 0}
	stats["sound_reasoning"] = {"verdict_correct": 4, "verdict_incorrect": 0, "point_correct": 0, "point_misses": 0}
	selected = db.get_adaptive_broadcast([], stats, "sound_reasoning")
	expect(str(selected.get("fallacy", "")) == "appeal_to_pity", "Once all categories have evidence, selection revisits the least secure category")
	db.broadcasts = [
		{"id": "weak_point", "fallacy": "weak_point"},
		{"id": "mixed", "fallacy": "mixed"},
	]
	stats = {
		"weak_point": {"verdict_correct": 3, "verdict_incorrect": 0, "point_correct": 0, "point_misses": 1},
		"mixed": {"verdict_correct": 1, "verdict_incorrect": 1, "point_correct": 1, "point_misses": 1},
	}
	selected = db.get_adaptive_broadcast([], stats, "")
	expect(str(selected.get("fallacy", "")) == "weak_point", "Adaptive selection prioritises a weak POINT skill rather than blending it into a stronger verdict score")
	db.broadcasts = original_broadcasts
	if failures.is_empty():
		print("ADAPTIVE SELECTION CONTRACT PASSED")
		quit(0)
	else:
		print("ADAPTIVE SELECTION CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
