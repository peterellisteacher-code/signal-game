extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(4):
		await process_frame

	# Navigate to session screen
	main._on_start_pressed()
	for _i in range(8):
		await process_frame

	# Capture using viewport screenshot (requires windowed mode, not headless)
	var img := root.get_viewport().get_texture().get_image()
	if img:
		img.save_png("res://qa/session-captured.png")
		print("Captured to qa/session-captured.png")
	else:
		print("ERROR: viewport texture is null (headless mode?)")
	quit(0)
