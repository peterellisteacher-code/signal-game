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
	state.current_broadcast = state.broadcasts_between_biases
	state.clarity = state.broadcasts_between_biases
	state.last_presented_category = ""
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(3):
		await process_frame
	main._start_broadcast()
	await process_frame
	expect(state.last_presented_category.is_empty(), "A bias interlude does not consume an adaptive broadcast category")
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("BIAS SELECTION CONTRACT PASSED")
		quit(0)
	else:
		print("BIAS SELECTION CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
