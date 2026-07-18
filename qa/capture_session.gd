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
	for _i in range(6):
		await process_frame

	# Capture the session screen
	var viewport := root.get_viewport()
	var image := viewport.get_texture().get_image()
	image.save_png("res://qa/session-programmatic.png")
	print("Captured session screen to qa/session-programmatic.png")
	quit(0)
