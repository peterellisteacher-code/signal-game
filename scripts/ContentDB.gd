extends Node
## Content database — loads and serves argument/fallacy/bias data from JSON

var broadcasts: Array = []
var biases: Array = []


func _ready() -> void:
	_load_content()


func _load_content() -> void:
	var file = FileAccess.open("res://ContentDB.json", FileAccess.READ)
	if file == null:
		push_error("Could not open ContentDB.json")
		return
	var text = file.get_as_text()
	var json = JSON.new()
	var error = json.parse(text)
	if error != OK:
		push_error("JSON parse error: ", json.get_error_message())
		return
	var data = json.data
	broadcasts = data.get("broadcasts", [])
	biases = data.get("biases", [])


func get_broadcasts_for_fallacy(fallacy_id: String) -> Array:
	var result: Array = []
	for b in broadcasts:
		if b.get("fallacy", "") == fallacy_id:
			result.append(b)
	return result


func get_random_broadcast(exclude_ids: Array = []) -> Dictionary:
	var available: Array = []
	for b in broadcasts:
		if not exclude_ids.has(b.get("id", "")):
			available.append(b)
	if available.is_empty():
		return {}
	available.shuffle()
	return available[0]


func get_adaptive_broadcast(exclude_ids: Array = [], fallacy_stats: Dictionary = {}, recent_category: String = "") -> Dictionary:
	var available: Array = []
	var by_category: Dictionary = {}
	for broadcast in broadcasts:
		if exclude_ids.has(broadcast.get("id", "")):
			continue
		available.append(broadcast)
		var category := str(broadcast.get("fallacy", "unknown"))
		if not by_category.has(category):
			by_category[category] = []
		by_category[category].append(broadcast)
	if available.is_empty():
		return {}

	var candidate_categories: Array = []
	for category in by_category:
		if _attempts_for(fallacy_stats, str(category)) == 0:
			candidate_categories.append(str(category))
	if candidate_categories.is_empty():
		candidate_categories = by_category.keys()
	candidate_categories = _avoid_immediate_repeat(candidate_categories, recent_category)

	var selected_category: String = str(candidate_categories[0])
	if candidate_categories.size() > 1:
		candidate_categories.sort_custom(func(a: String, b: String) -> bool:
			var a_accuracy := _accuracy_for(fallacy_stats, a)
			var b_accuracy := _accuracy_for(fallacy_stats, b)
			if is_equal_approx(a_accuracy, b_accuracy):
				return _attempts_for(fallacy_stats, a) < _attempts_for(fallacy_stats, b)
			return a_accuracy < b_accuracy
		)
		var lowest_accuracy := _accuracy_for(fallacy_stats, str(candidate_categories[0]))
		var tied_lowest: Array = []
		for category in candidate_categories:
			if is_equal_approx(_accuracy_for(fallacy_stats, str(category)), lowest_accuracy):
				tied_lowest.append(category)
		tied_lowest.shuffle()
		selected_category = str(tied_lowest[0])

	var choices: Array = by_category[selected_category]
	choices.shuffle()
	return choices[0]


func _avoid_immediate_repeat(categories: Array, recent_category: String) -> Array:
	if categories.size() <= 1 or recent_category.is_empty():
		return categories
	var filtered: Array = []
	for category in categories:
		if str(category) != recent_category:
			filtered.append(category)
	return filtered if not filtered.is_empty() else categories


func _attempts_for(fallacy_stats: Dictionary, category: String) -> int:
	if not fallacy_stats.has(category):
		return 0
	var entry: Dictionary = fallacy_stats[category]
	return int(entry.get("verdict_correct", 0)) + int(entry.get("verdict_incorrect", 0)) + int(entry.get("point_correct", 0)) + int(entry.get("point_misses", 0))


func _accuracy_for(fallacy_stats: Dictionary, category: String) -> float:
	if not fallacy_stats.has(category):
		return 0.0
	var entry: Dictionary = fallacy_stats[category]
	var verdict_attempts := int(entry.get("verdict_correct", 0)) + int(entry.get("verdict_incorrect", 0))
	var point_attempts := int(entry.get("point_correct", 0)) + int(entry.get("point_misses", 0))
	var weakest_skill := 1.0
	if verdict_attempts > 0:
		weakest_skill = minf(weakest_skill, float(entry.get("verdict_correct", 0)) / float(verdict_attempts))
	if point_attempts > 0:
		weakest_skill = minf(weakest_skill, float(entry.get("point_correct", 0)) / float(point_attempts))
	return weakest_skill


func get_bias_ids() -> Array:
	var ids: Array = []
	for b in biases:
		ids.append(b.get("id", ""))
	return ids


func get_bias_data(bias_id: String) -> Dictionary:
	for b in biases:
		if b.get("id", "") == bias_id:
			return b
	return {}


func get_fallacy_count() -> int:
	var names: Dictionary = {}
	for b in broadcasts:
		var name = b.get("reveal", {}).get("name", "")
		if name != "":
			names[name] = true
	return names.size()
