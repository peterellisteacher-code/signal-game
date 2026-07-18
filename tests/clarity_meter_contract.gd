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
	var original_settings = state.settings.duplicate(true)
	state.settings.reduced_motion = true
	state.settings.high_contrast = true
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(3):
		await process_frame
	var meter = main.get_node("ClarityMeter")
	var background = meter.get_node("BarBG")
	meter.update_meter(12, 12)
	expect(is_equal_approx(meter.bar.size.x, background.size.x), "A fully restored signal fills the full meter background")
	expect(meter.label.text == "SIGNAL RESTORED", "Full clarity uses an explicit non-colour status label")
	expect(meter.bar.color == Color(0.1, 1.0, 0.85, 1.0), "High contrast uses a bright, stable clarity colour")
	expect(is_equal_approx(meter.glow.modulate.a, 0.35), "Reduced motion uses a stable restoration glow instead of an infinite pulse")
	meter.update_meter(20, 12)
	expect(is_equal_approx(meter.bar.size.x, background.size.x), "Meter clamps over-complete values to its visible range")
	state.settings = original_settings
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("CLARITY METER CONTRACT PASSED")
		quit(0)
	else:
		print("CLARITY METER CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
