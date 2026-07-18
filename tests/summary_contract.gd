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
	state.record_verdict("demo", "equivocation", false)
	state.record_point_attempt("equivocation", false)
	state.record_verdict("demo2", "ad_hominem", true)
	state.record_point_attempt("ad_hominem", true)
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(3):
		await process_frame
	var summary = main.get_node("SummaryContainer")
	expect(summary.has_signal("play_again_requested") and summary.has_signal("title_return_requested"), "Summary exposes navigation requests instead of calling parent methods directly")
	var calibration_label = summary.get_node_or_null("Panel3/VBox3/CalibrationLabel")
	expect(calibration_label is Label, "Summary contains a learner-facing calibration lens")
	if calibration_label is Label:
		summary.update_results(1, 12, 1, 1, {"Equivocation": true}, {})
		expect("Equivocation" in calibration_label.text, "Summary names a pattern worth revisiting")
		expect("NEXT EXERCISE" in calibration_label.text, "Summary frames calibration as a next step, not a grade")
		expect("locating the exact unsupported step" in calibration_label.text, "Summary names the distinct reasoning action that needs practice")

	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("SUMMARY CONTRACT PASSED")
		quit(0)
	else:
		print("SUMMARY CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
