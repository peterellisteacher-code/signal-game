extends SceneTree

var failures: Array[String] = []
var dismissed_count := 0

func _init() -> void:
	call_deferred("_run")

func expect(condition: bool, message: String) -> void:
	if condition:
		print("PASS: " + message)
	else:
		failures.append(message)
		print("FAIL: " + message)

func _on_reveal_dismissed() -> void:
	dismissed_count += 1

func _run() -> void:
	var state = root.get_node("GameState")
	var original_reduced_motion = state.settings.reduced_motion
	state.settings.reduced_motion = true
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(3):
		await process_frame
	var reveal = main.get_node("RevealCard")
	reveal.dismissed.connect(_on_reveal_dismissed)
	reveal.show_reveal("Pattern", {"plain": "Explanation.", "tell": "Check [the support] first."}, 0)
	expect(reveal.tell_label.text == "Check [the support] first.", "Reveal tell text renders as literal learner-facing text, not raw BBCode")
	reveal._on_dismiss()
	reveal._on_dismiss()
	expect(dismissed_count == 1, "Rapid repeated dismiss actions resolve the reveal only once")
	state.settings.reduced_motion = original_reduced_motion
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("REVEAL CONTRACT PASSED")
		quit(0)
	else:
		print("REVEAL CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
