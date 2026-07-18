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
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(3):
		await process_frame
	var accessibility = main.get_node_or_null("AccessibilityContainer")
	expect(accessibility != null, "The title screen includes a dedicated accessibility panel")
	if accessibility:
		expect(accessibility.get_node_or_null("Panel/VBox/TextScaleBtn") != null, "Accessibility panel provides text-size controls")
		expect(accessibility.get_node_or_null("Panel/VBox/HighContrastBtn") != null, "Accessibility panel provides high-contrast controls")
		expect(accessibility.get_node_or_null("Panel/VBox/ReducedMotionBtn") != null, "Accessibility panel provides reduced-motion controls")
	state.settings.text_scale = 1.15
	state.settings.high_contrast = true
	main._apply_settings()
	expect(is_equal_approx(main.scale.x, 1.15) and is_equal_approx(main.position.x, -96.0), "Text scaling keeps the full interface centred rather than clipping from the top-left")
	main._camera_shake(4.0)
	main._process(0.016)
	main.shake_intensity = 0.0
	main._process(0.016)
	expect(is_equal_approx(main.position.x, -96.0) and is_equal_approx(main.position.y, -54.0), "Camera shake restores the scaled interface to its centred layout position")
	expect(main.title_bg.color == Color(0.015, 0.02, 0.06, 1.0), "High contrast makes the background materially darker")
	state.settings = original_settings
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("ACCESSIBILITY CONTRACT PASSED")
		quit(0)
	else:
		print("ACCESSIBILITY CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
