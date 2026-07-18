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
	var state = root.get_node("GameState")
	state.reset_run()
	state.best_streak = 7
	state.gallery_fallacies["old"] = true
	state.reset_run()
	expect(state.best_streak == 0, "A new run resets the best streak")
	expect(state.gallery_fallacies.is_empty(), "A new run resets the per-run pattern archive")
	state.record_correct("", "Malformed")
	expect(state.current_broadcast == 0 and state.seen_item_ids.is_empty(), "An empty content ID cannot award clarity or corrupt the seen pool")
	for index in range(state.total_broadcasts + 1):
		state.record_correct("capacity_%d" % index, "Pattern")
	expect(state.clarity == state.total_broadcasts and state.current_broadcast == state.total_broadcasts, "Progress cannot exceed the configured session length")
	state.reset_run()
	state.record_verdict("diagnostic", "equivocation", true)
	state.record_point_attempt("equivocation", false)
	var lenses: Array = state.get_calibration_summary()
	expect(lenses.size() == 1 and lenses[0].get("focus", "") == "point" and is_zero_approx(float(lenses[0].get("accuracy", 1.0))), "Calibration identifies the weaker reasoning action instead of blending verdict and POINT scores")
	state.reset_run()
	expect(state.has_method("record_skipped"), "GameState can safely quarantine corrupt content")
	expect(state.has_method("record_verdict"), "GameState records verdict calibration")
	expect(state.has_method("record_point_attempt"), "GameState records POINT calibration")
	if state.has_method("record_skipped"):
		state.record_skipped("corrupt_item")
		expect(state.seen_item_ids.has("corrupt_item"), "Skipped content leaves the selection pool")
		expect(state.current_broadcast == 1, "Skipped content advances without awarding clarity")
		expect(state.clarity == 0, "Skipped content does not award clarity")
	if state.has_method("record_verdict"):
		state.record_verdict("demo", "equivocation", false)
		expect(state.verdict_incorrect == 1, "Incorrect verdicts are counted")
	if state.has_method("record_point_attempt"):
		state.record_point_attempt("equivocation", false)
		expect(state.fallacy_stats.get("equivocation", {}).get("point_misses", 0) == 1, "Missed POINT attempts inform calibration")

	if failures.is_empty():
		print("GAME STATE CONTRACT PASSED")
		quit(0)
	else:
		print("GAME STATE CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
