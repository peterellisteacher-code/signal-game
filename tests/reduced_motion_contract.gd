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
	var original_reduced_motion = state.settings.reduced_motion
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(3):
		await process_frame
	var glitch = main.get_node("GlitchFX")
	glitch.set_corruption(0.7)
	glitch.shader_material.set_shader_parameter("time_offset", 0.0)
	state.settings.reduced_motion = true
	glitch._process(0.016)
	expect(is_zero_approx(float(glitch.shader_material.get_shader_parameter("time_offset"))), "Reduced motion disables continuous glitch jitter")
	main._show_screen(state.GameScreen.TITLE)
	expect(is_equal_approx(main.title_container.modulate.a, 1.0), "Reduced motion skips screen-fade transitions")
	var reveal = main.get_node("RevealCard")
	reveal.show_reveal("Pattern", {"plain": "A short explanation.", "tell": "Check the support."}, 0)
	expect(is_equal_approx(reveal.modulate.a, 1.0) and is_zero_approx(reveal.panel.position.y), "Reduced motion presents the reveal without a slide-in animation")
	reveal._on_dismiss()
	expect(not reveal.visible, "Reduced motion dismisses the reveal without an exit animation")
	state.settings.reduced_motion = original_reduced_motion
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("REDUCED MOTION CONTRACT PASSED")
		quit(0)
	else:
		print("REDUCED MOTION CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
