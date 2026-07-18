extends Control
## A restrained live waveform: the argument's state is visible as a signal, never as an answer key.

var corruption_amount: float = 0.72
var scan_phase: float = 0.0
var clear_flash: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	queue_redraw()


func set_corruption(amount: float) -> void:
	corruption_amount = clampf(amount, 0.0, 1.0)
	queue_redraw()


func trigger_clear() -> void:
	clear_flash = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if not GameState.settings.get("reduced_motion", false):
		scan_phase = fmod(scan_phase + delta * 1.25, TAU)
	if clear_flash > 0.0:
		clear_flash = maxf(0.0, clear_flash - delta * 2.6)
	if not GameState.settings.get("reduced_motion", false) or clear_flash > 0.0:
		queue_redraw()


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var high_contrast: bool = GameState.settings.get("high_contrast", false)
	var grid_alpha := 0.13 if high_contrast else 0.065
	var line_alpha := 0.82 if high_contrast else 0.50
	var grid_color := Color(0.10, 0.85, 0.94, grid_alpha)
	var spacing := 56.0
	for x in range(0, int(size.x) + 1, int(spacing)):
		draw_line(Vector2(x, 0), Vector2(x, size.y), grid_color, 1.0)
	for y in range(0, int(size.y) + 1, int(spacing)):
		draw_line(Vector2(0, y), Vector2(size.x, y), grid_color, 1.0)

	var base_y := size.y * 0.52
	var amplitude := lerpf(12.0, 44.0, corruption_amount)
	var points := PackedVector2Array()
	var segments: int = max(36, int(size.x / 12.0))
	for i in range(segments + 1):
		var x := float(i) / float(segments) * size.x
		var harmonic := sin(x * 0.021 + scan_phase) * 0.68 + sin(x * 0.067 - scan_phase * 0.7) * 0.22
		var fracture := 0.0
		if corruption_amount > 0.28:
			fracture = sin(x * 0.173 + scan_phase * 2.0) * corruption_amount * 14.0
		points.append(Vector2(x, base_y + (harmonic * amplitude) + fracture))

	var signal_color := Color(0.25, 0.91, 0.95, line_alpha + clear_flash * 0.18)
	if corruption_amount > 0.58:
		signal_color = Color(0.91, 0.48, 0.88, line_alpha + clear_flash * 0.18)
	draw_polyline(points, signal_color, 2.0 if high_contrast else 1.5, true)

	if corruption_amount > 0.48:
		var shard_color := Color(1.0, 0.70, 0.36, 0.18 + corruption_amount * 0.18)
		for i in range(8):
			var x := fmod((float(i) * 173.0 + scan_phase * 71.0), maxf(1.0, size.x))
			var y := base_y + sin(float(i) * 2.2 + scan_phase) * amplitude
			draw_line(Vector2(x, y - 12.0), Vector2(x + 18.0, y + 10.0), shard_color, 1.0)

	if clear_flash > 0.0:
		var pulse := 110.0 + (1.0 - clear_flash) * 240.0
		draw_circle(Vector2(size.x * 0.5, base_y), pulse, Color(0.25, 0.98, 0.75, clear_flash * 0.10), false, 2.0)
