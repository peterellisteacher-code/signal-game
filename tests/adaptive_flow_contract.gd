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
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(3):
		await process_frame
	main._start_broadcast()
	await process_frame
	var presented_category = state.get("last_presented_category")
	expect(presented_category is String and not String(presented_category).is_empty(), "Starting a broadcast records a category for adaptive sequencing")
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("ADAPTIVE FLOW CONTRACT PASSED")
		quit(0)
	else:
		print("ADAPTIVE FLOW CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
