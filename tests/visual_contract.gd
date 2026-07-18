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
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(3):
		await process_frame
	var field = main.get_node_or_null("SessionContainer/SignalField")
	expect(field is Control, "Session has a non-interactive signal field behind the argument")
	if field:
		expect(field.has_method("set_corruption"), "Signal field reacts to the reasoning state")
		field.set_corruption(0.42)
		expect(is_equal_approx(field.corruption_amount, 0.42), "Signal field stores the current corruption level")
		expect(field.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Signal field never blocks learning controls")
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("VISUAL CONTRACT PASSED")
		quit(0)
	else:
		print("VISUAL CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
