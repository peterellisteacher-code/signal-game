extends Control
## Clarity Meter — shows progress toward restoring the signal without relying on colour alone.

@onready var bar = $Bar
@onready var bar_bg = $BarBG
@onready var label = $Label
@onready var glow = $Glow

var target_width: float = 0.0
var last_ratio: float = 0.0
var glow_tween: Tween
var bar_tween: Tween


func _ready() -> void:
	bar.size.x = 0.0
	label.text = "SIGNAL CLARITY"
	set_high_contrast(bool(GameState.settings.get("high_contrast", false)))


func set_high_contrast(enabled: bool) -> void:
	bar_bg.color = Color(0.0, 0.0, 0.0, 0.96) if enabled else Color(0.05, 0.05, 0.12, 0.8)
	label.add_theme_color_override("font_color", Color.WHITE if enabled else Color(0.82, 0.94, 1.0, 1.0))
	if enabled:
		bar.color = Color(0.1, 1.0, 0.85, 1.0)
	else:
		bar.color = _clarity_color(last_ratio)


func _clarity_color(ratio: float) -> Color:
	if GameState.settings.get("high_contrast", false):
		return Color(0.1, 1.0, 0.85, 1.0)
	return Color(
		lerp(1.0, 0.0, ratio),
		lerp(0.3, 0.9, ratio),
		lerp(0.2, 0.82, ratio)
	)


func update_meter(current: int, total: int) -> void:
	var safe_total := maxi(total, 1)
	last_ratio = clampf(float(current) / float(safe_total), 0.0, 1.0)
	target_width = bar_bg.size.x * last_ratio
	var color := _clarity_color(last_ratio)

	# Update label text immediately for screen readers, before visual tween
	label.text = "SIGNAL CLARITY  %d/%d" % [clampi(current, 0, safe_total), safe_total]
	if last_ratio >= 1.0:
		label.text = "SIGNAL RESTORED"

	# Bar animation — kill previous tween to prevent jitter on rapid updates
	if bar_tween and bar_tween.is_valid():
		bar_tween.kill()
	if GameState.settings.get("reduced_motion", false):
		bar.size.x = target_width
		bar.color = color
	else:
		bar_tween = create_tween()
		bar_tween.tween_property(bar, "size:x", target_width, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		bar_tween.parallel().tween_property(bar, "color", color, 0.4)

	if last_ratio >= 1.0:
		glow.visible = true
		if glow_tween and glow_tween.is_valid():
			glow_tween.kill()
		if GameState.settings.get("reduced_motion", false):
			glow.modulate.a = 0.35
		else:
			glow_tween = create_tween()
			glow_tween.tween_property(glow, "modulate:a", 0.6, 0.5)
			glow_tween.tween_property(glow, "modulate:a", 0.2, 0.5)
			glow_tween.set_loops()
	else:
		glow.visible = false
		if glow_tween and glow_tween.is_valid():
			glow_tween.kill()
			glow_tween = null
