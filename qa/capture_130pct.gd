extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(4):
		await process_frame

	# Set text scale to 130% and navigate to session
	var game_state = root.get_node_or_null("GameState")
	if game_state:
		game_state.settings.text_scale = 1.30
	main._apply_settings()
	main._on_start_pressed()
	for _i in range(8):
		await process_frame

	var img := root.get_viewport().get_texture().get_image()
	if img:
		img.save_png("res://qa/session-130pct.png")
		print("Captured 130% session to qa/session-130pct.png")
	else:
		print("ERROR: viewport texture is null")
	quit(0)
