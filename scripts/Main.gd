extends Control
## Main controller — manages screen states (Title, HowToPlay, Session, Bias, Summary)

@onready var title_container = $TitleContainer
@onready var accessibility_container = $AccessibilityContainer
@onready var howto_container = $HowToPlayContainer
@onready var session_container = $SessionContainer
@onready var bias_container = $BiasInterludeContainer
@onready var summary_container = $SummaryContainer
@onready var clarity_meter = $ClarityMeter
@onready var broadcast_presenter = $SessionContainer/BroadcastPresenter
@onready var reveal_card = $RevealCard
@onready var glitch_fx = $GlitchFX
@onready var title_bg = $TitleBG
@onready var signal_field = $SessionContainer/SignalField

# Audio
@onready var sfx_correct = $SFXCorrect
@onready var sfx_miss = $SFXMiss
@onready var sfx_shatter = $SFXShatter
@onready var sfx_reveal = $SFXReveal
@onready var music = $Music

# Button refs
var start_btn: Button
var howto_btn: Button
var settings_btn: Button
var howto_back_btn: Button
var text_scale_btn: Button
var high_contrast_btn: Button
var reduced_motion_btn: Button
var sound_btn: Button
var accessibility_back_btn: Button

# State
var is_processing_correct: bool = false  # Guard against rapid re-clicks during animation chain

# Camera shake
var shake_intensity: float = 0.0
var shake_decay: float = 8.0
var layout_offset: Vector2 = Vector2.ZERO
var shake_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	start_btn = title_container.get_node("StartBtn")
	howto_btn = title_container.get_node("HowToBtn")
	settings_btn = title_container.get_node("SettingsBtn")
	howto_back_btn = howto_container.get_node("Panel/VBox/HowToBackBtn")
	text_scale_btn = accessibility_container.get_node("Panel/VBox/TextScaleBtn")
	high_contrast_btn = accessibility_container.get_node("Panel/VBox/HighContrastBtn")
	reduced_motion_btn = accessibility_container.get_node("Panel/VBox/ReducedMotionBtn")
	sound_btn = accessibility_container.get_node("Panel/VBox/SoundBtn")
	accessibility_back_btn = accessibility_container.get_node("Panel/VBox/BackBtn")
	
	start_btn.pressed.connect(_on_start_pressed)
	howto_btn.pressed.connect(_on_how_to_play_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	howto_back_btn.pressed.connect(_on_howto_back_pressed)
	text_scale_btn.pressed.connect(_on_text_scale_pressed)
	high_contrast_btn.pressed.connect(_on_high_contrast_pressed)
	reduced_motion_btn.pressed.connect(_on_reduced_motion_pressed)
	sound_btn.pressed.connect(_on_sound_pressed)
	accessibility_back_btn.pressed.connect(_on_accessibility_back_pressed)
	
	_connect_signals()
	_apply_settings()
	_refresh_accessibility_controls()
	_add_logo_to_title()
	_add_background_texture()
	_add_menu_button()
	_add_session_frame()
	_show_screen(GameState.GameScreen.TITLE)
	_start_music()


func _exit_tree() -> void:
	# Release audio stream references so Godot can clean up Ogg resources.
	# Setting stream to null is sufficient; queue_free during _exit_tree
	# is ineffective since nodes are already being freed.
	if music:
		music.stop()
		music.stream = null
	if sfx_correct:
		sfx_correct.stream = null
	if sfx_miss:
		sfx_miss.stream = null
	if sfx_shatter:
		sfx_shatter.stream = null
	if sfx_reveal:
		sfx_reveal.stream = null


func _process(delta: float) -> void:
	if shake_intensity > 0.01:
		shake_intensity *= exp(-shake_decay * delta)
		shake_offset = Vector2(
			randf_range(-1, 1) * shake_intensity,
			randf_range(-1, 1) * shake_intensity
		)
	else:
		shake_intensity = 0.0
		shake_offset = Vector2.ZERO
	position = layout_offset + shake_offset


# ============================================================
# SCREEN MANAGEMENT — with transitions
# ============================================================

func _connect_signals() -> void:
	broadcast_presenter.verdict_resolved.connect(_on_verdict_resolved)
	broadcast_presenter.verdict_incorrect.connect(_on_verdict_incorrect)
	broadcast_presenter.point_phase_started.connect(_on_point_phase_started)
	broadcast_presenter.pointed_correctly.connect(_on_correct_point)
	broadcast_presenter.pointed_incorrectly.connect(_on_incorrect_point)
	broadcast_presenter.request_nudge.connect(_on_request_nudge)
	broadcast_presenter.lens_requested.connect(_on_lens_requested)
	broadcast_presenter.broadcast_failed.connect(_on_broadcast_failed)
	summary_container.play_again_requested.connect(_on_play_again_pressed)
	summary_container.title_return_requested.connect(_on_title_return_pressed)


func _apply_settings() -> void:
	var s = GameState.settings
	var text_scale := clampf(float(s.text_scale), 1.0, 1.30)
	scale = Vector2.ONE * text_scale
	layout_offset = get_viewport_rect().size * ((1.0 - text_scale) * 0.5)
	position = layout_offset + shake_offset
	title_bg.color = Color(0.015, 0.02, 0.06, 1.0) if bool(s.high_contrast) else Color(0.08, 0.08, 0.20, 1.0)
	clarity_meter.set_high_contrast(bool(s.high_contrast))


func _show_screen(screen: GameState.GameScreen) -> void:
	GameState.current_screen = screen
	
	match screen:
		GameState.GameScreen.TITLE:
			_transition_to(title_container, [accessibility_container, howto_container, session_container, bias_container, summary_container])
			glitch_fx.set_corruption(0.7)
			signal_field.set_corruption(0.72)
			clarity_meter.visible = false
		GameState.GameScreen.HOW_TO_PLAY:
			_transition_to(howto_container, [title_container, accessibility_container, session_container, bias_container, summary_container])
			glitch_fx.set_corruption(0.7)
			signal_field.set_corruption(0.72)
			clarity_meter.visible = false
		GameState.GameScreen.SETTINGS:
			_transition_to(accessibility_container, [title_container, howto_container, session_container, bias_container, summary_container])
			glitch_fx.set_corruption(0.42)
			signal_field.set_corruption(0.42)
			clarity_meter.visible = false
			text_scale_btn.call_deferred("grab_focus")
		GameState.GameScreen.SESSION:
			_transition_to(session_container, [title_container, accessibility_container, howto_container, bias_container, summary_container])
			glitch_fx.set_corruption(0.7)
			signal_field.set_corruption(0.72)
			clarity_meter.visible = true
			_start_broadcast()
		GameState.GameScreen.BIAS_INTERLUDE:
			_transition_to(bias_container, [title_container, accessibility_container, howto_container, session_container, summary_container])
			glitch_fx.set_corruption(0.35)
			signal_field.set_corruption(0.58)
			clarity_meter.visible = false
		GameState.GameScreen.SUMMARY:
			_transition_to(summary_container, [title_container, accessibility_container, howto_container, session_container, bias_container])
			glitch_fx.set_corruption(0.0)
			signal_field.set_corruption(0.0)
			signal_field.trigger_clear()
			clarity_meter.visible = false
			_update_summary()


func _transition_to(show_node: Control, hide_nodes: Array) -> void:
	# Hide others instantly, then fade in the target
	for node in hide_nodes:
		if node != show_node:
			node.visible = false
	
	show_node.modulate.a = 0.0
	show_node.visible = true
	if GameState.settings.reduced_motion:
		show_node.modulate.a = 1.0
		return
	var tween = create_tween()
	tween.tween_property(show_node, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ============================================================
# TITLE SCREEN
# ============================================================

func _add_logo_to_title() -> void:
	# Draw a clean geometric logo programmatically — crisp at any resolution
	var logo := Control.new()
	logo.size = Vector2(100, 100)  # Explicit size — plain Control parent doesn't query minimum size
	logo.custom_minimum_size = Vector2(100, 100)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.draw.connect(_draw_logo.bind(logo))
	var title_label := title_container.get_node("TitleLabel")
	# Center horizontally in the title container (600px wide, logo is 100px)
	logo.position = Vector2(250.0, title_label.position.y - 110.0)
	title_container.add_child(logo)
	title_container.move_child(logo, title_label.get_index())
	# Push existing children down to make room
	title_label.position.y += 30
	var subtitle_label := title_container.get_node("SubtitleLabel")
	subtitle_label.position.y += 30
	var win_label := title_container.get_node("WinConditionLabel")
	win_label.position.y += 30
	var start := title_container.get_node("StartBtn")
	start.position.y += 30
	var howto := title_container.get_node("HowToBtn")
	howto.position.y += 30
	var settings := title_container.get_node("SettingsBtn")
	settings.position.y += 30

func _draw_logo(canvas: Control) -> void:
	var center := canvas.size / 2.0
	var radius := 36.0
	var color := Color(0.0, 0.9, 0.82, 0.9)  # Teal accent
	var inner_color := Color(0.0, 0.9, 0.82, 0.4)
	# Outer ring
	canvas.draw_arc(center, radius, 0, TAU, 48, color, 2.5, true)
	# Inner circle
	canvas.draw_circle(center, radius * 0.35, inner_color)
	# Three radiating spokes (signal/reasoning motif)
	for i in range(3):
		var angle := TAU * i / 3.0 - PI / 2.0
		var dir := Vector2(cos(angle), sin(angle))
		var start := center + dir * radius * 0.45
		var end := center + dir * radius * 0.85
		canvas.draw_line(start, end, color, 2.0, true)
	# Central node
	canvas.draw_circle(center, 6.0, color)


func _add_background_texture() -> void:
	var bg_texture := load("res://assets/images/bg_texture.png") as Texture2D
	if not bg_texture:
		return
	var bg := TextureRect.new()
	bg.texture = bg_texture
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Place above TitleBG (which is opaque) but below UI containers
	bg.modulate.a = 0.25  # Subtle texture layer
	add_child(bg)
	move_child(bg, title_bg.get_index() + 1)  # Above TitleBG, below everything else


func _add_menu_button() -> void:
	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.custom_minimum_size = Vector2(80, 36)
	menu_btn.add_theme_font_size_override("font_size", 13)
	menu_btn.add_theme_color_override("font_color", Color(0.96, 0.96, 1.0, 0.5))
	# Position in top-right corner of the session container
	menu_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu_btn.offset_left = -100
	menu_btn.offset_top = 8
	menu_btn.offset_right = -12
	menu_btn.offset_bottom = 44
	menu_btn.pressed.connect(_on_menu_pressed)
	session_container.add_child(menu_btn)


func _add_session_frame() -> void:
	# Corner brackets around the argument area — visual containment without
	# telegraphing anything about the current argument's content.
	var frame := Control.new()
	frame.name = "SessionFrame"
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(_draw_session_frame.bind(frame))
	session_container.add_child(frame)
	session_container.move_child(frame, 0)  # Behind presenter, above SignalField


func _draw_session_frame(canvas: Control) -> void:
	# Brackets around the BroadcastPresenter area (720×476 centered at 640,360)
	var cx := canvas.size.x / 2.0
	var cy := canvas.size.y / 2.0
	var w := 384.0   # half-width of presenter area + margin
	var h := 262.0   # half-height + margin
	var arm := 22.0  # bracket arm length
	var col := Color(0.36, 0.72, 0.94, 0.22)  # Steel blue, very faint
	var lw := 2.0
	# Four corner brackets: top-left, top-right, bottom-left, bottom-right
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := Vector2(cx + sx * w, cy + sy * h)
			var h_end := corner + Vector2(-sx * arm, 0)
			var v_end := corner + Vector2(0, -sy * arm)
			canvas.draw_line(corner, h_end, col, lw, true)
			canvas.draw_line(corner, v_end, col, lw, true)


func _on_menu_pressed() -> void:
	GameState.reset_run()
	is_processing_correct = false
	Engine.time_scale = 1.0  # Defensive: unfreeze if hit-stop was active
	_show_screen(GameState.GameScreen.TITLE)


func _on_start_pressed() -> void:
	if GameState.settings.sound_enabled and sfx_reveal.stream:
		_play_sfx(sfx_reveal, 1.0)
	GameState.reset_run()
	is_processing_correct = false
	_show_screen(GameState.GameScreen.SESSION)


func _on_how_to_play_pressed() -> void:
	_show_screen(GameState.GameScreen.HOW_TO_PLAY)


func _on_howto_back_pressed() -> void:
	_show_screen(GameState.GameScreen.TITLE)


func _on_settings_pressed() -> void:
	_show_screen(GameState.GameScreen.SETTINGS)


func _on_text_scale_pressed() -> void:
	var scale_steps: Array[float] = [1.0, 1.15, 1.30]
	var current_scale := float(GameState.settings.text_scale)
	var next_index := 0
	for index in range(scale_steps.size()):
		if is_equal_approx(scale_steps[index], current_scale):
			next_index = (index + 1) % scale_steps.size()
			break
	GameState.settings.text_scale = scale_steps[next_index]
	_apply_settings()
	_refresh_accessibility_controls()


func _on_high_contrast_pressed() -> void:
	GameState.settings.high_contrast = not bool(GameState.settings.high_contrast)
	_apply_settings()
	_refresh_accessibility_controls()


func _on_reduced_motion_pressed() -> void:
	GameState.settings.reduced_motion = not bool(GameState.settings.reduced_motion)
	_refresh_accessibility_controls()


func _on_sound_pressed() -> void:
	GameState.settings.sound_enabled = not bool(GameState.settings.sound_enabled)
	if GameState.settings.sound_enabled:
		_start_music()
	else:
		music.stop()
	_refresh_accessibility_controls()


func _on_accessibility_back_pressed() -> void:
	_show_screen(GameState.GameScreen.TITLE)


func _refresh_accessibility_controls() -> void:
	var percent := int(round(float(GameState.settings.text_scale) * 100.0))
	text_scale_btn.text = "TEXT SIZE: %d%%" % percent
	high_contrast_btn.text = "HIGH CONTRAST: " + ("ON" if GameState.settings.high_contrast else "OFF")
	reduced_motion_btn.text = "REDUCED MOTION: " + ("ON" if GameState.settings.reduced_motion else "OFF")
	sound_btn.text = "SOUND: " + ("ON" if GameState.settings.sound_enabled else "OFF")


# ============================================================
# SESSION (GAMEPLAY)
# ============================================================

func _start_broadcast() -> void:
	if GameState.is_run_complete():
		_show_screen(GameState.GameScreen.SUMMARY)
		return
	
	if GameState.should_show_bias_interlude():
		_start_bias_interlude()
		return

	var broadcast = ContentDB.get_adaptive_broadcast(
		GameState.seen_item_ids,
		GameState.fallacy_stats,
		GameState.last_presented_category
	)
	if broadcast.is_empty():
		broadcast_presenter.show_archive_unavailable()
		clarity_meter.update_meter(GameState.clarity, GameState.total_broadcasts)
		return
	GameState.record_presented_category(str(broadcast.get("fallacy", "unknown")))
	
	# Unlock input for new broadcast
	broadcast_presenter.unlock_input()
	is_processing_correct = false
	Engine.time_scale = 1.0  # Defensive: ensure scale is reset
	broadcast_presenter.setup(broadcast)
	clarity_meter.update_meter(GameState.clarity, GameState.total_broadcasts)

# Signal emitted when broadcast cannot be loaded (invalid data, pool exhausted)
signal broadcast_failed


func _start_bias_interlude() -> void:
	var bias_data = GameState.get_next_bias()
	if bias_data.is_empty():
		_start_broadcast()
		return
	bias_container.setup(bias_data)
	if not bias_container.done.is_connected(_on_bias_done):
		bias_container.done.connect(_on_bias_done)
	GameState.consume_bias_milestone()  # Prevent double-fire
	_show_screen(GameState.GameScreen.BIAS_INTERLUDE)


func _on_bias_done() -> void:
	GameState.gallery_biases[bias_container.current_bias_name] = true
	# _show_screen(SESSION) starts exactly one next broadcast.
	_show_screen(GameState.GameScreen.SESSION)


func _on_verdict_resolved(is_clean: bool) -> void:
	var category := str(broadcast_presenter.current_data.get("fallacy", "sound_reasoning"))
	GameState.record_verdict(broadcast_presenter.current_id, category, true)
	if is_clean:
		# A sound argument is a successful judgement, not an empty obstacle.
		_on_correct_point(str(broadcast_presenter.current_reveal.get("name", "Sound reasoning")))
		return
	if GameState.settings.sound_enabled and sfx_correct.stream:
		_play_sfx(sfx_correct, randf_range(0.96, 1.04))
	glitch_fx.set_corruption(0.52)
	signal_field.set_corruption(0.52)


func _on_verdict_incorrect(_chosen: String, _expected: String) -> void:
	var category := str(broadcast_presenter.current_data.get("fallacy", "sound_reasoning"))
	GameState.record_verdict(broadcast_presenter.current_id, category, false)
	GameState.record_nudge()
	GameState.reset_streak()
	if GameState.settings.sound_enabled and sfx_miss.stream:
		_play_sfx(sfx_miss, 0.82)
	# hint_label visibility is handled by show_nudge via request_nudge signal


func _on_point_phase_started() -> void:
	signal_field.set_corruption(0.82)
	if not GameState.settings.reduced_motion:
		_camera_shake(1.5)


func _on_broadcast_failed(_item_id: String, _reason: String) -> void:
	# A corrupt data record should never look like learner failure or re-enter setup.
	GameState.record_skipped(_item_id)
	call_deferred("_start_broadcast")


# ============================================================
# CORRECT POINT → full juice sequence
# ============================================================

func _on_correct_point(fallacy_name: String) -> void:
	if is_processing_correct:
		return  # GUARD: prevent re-entrant calls from rapid clicks
	
	is_processing_correct = true
	if broadcast_presenter.current_status == "fallacious":
		GameState.record_point_attempt(str(broadcast_presenter.current_data.get("fallacy", "unknown")), true)
	GameState.record_correct(broadcast_presenter.current_id, fallacy_name)
	
	# Hit-stop (70ms)
	if not GameState.settings.reduced_motion:
		await _hit_stop(0.07)
	
	# Camera shake (C8 triplet component)
	if not GameState.settings.reduced_motion:
		_camera_shake(4.0)  # 4px shake, decays
	
	# Shatter visual + audio
	glitch_fx.shatter_pulse()
	if GameState.settings.sound_enabled and sfx_shatter.stream:
		_play_sfx(sfx_shatter, randf_range(0.9, 1.1))
	
	# World snap to clear (visual reward)
	var tween = create_tween()
	tween.tween_method(glitch_fx.set_corruption, 0.7, 0.0, 0.4)
	signal_field.set_corruption(0.0)
	signal_field.trigger_clear()
	
	# Reveal progression is learner-controlled: read it, then choose Continue.
	var dismissed = false
	var on_dismiss = func(): dismissed = true
	reveal_card.dismissed.connect(on_dismiss, CONNECT_ONE_SHOT)
	reveal_card.show_reveal(fallacy_name, broadcast_presenter.current_reveal, GameState.current_streak)
	if GameState.settings.sound_enabled and sfx_reveal.stream:
		_play_sfx(sfx_reveal, 1.0 + GameState.current_streak * 0.02)
	
	clarity_meter.update_meter(GameState.clarity, GameState.total_broadcasts)
	
	while not dismissed:
		await get_tree().process_frame
	
	_next_after_correct()


func _next_after_correct() -> void:
	# Tween corruption back up for next broadcast
	var tween = create_tween()
	tween.tween_method(glitch_fx.set_corruption, 0.0, 0.7, 0.3).set_trans(Tween.TRANS_CUBIC)
	
	if GameState.is_run_complete():
		_show_screen(GameState.GameScreen.SUMMARY)
	elif GameState.should_show_bias_interlude():
		_start_bias_interlude()
	else:
		_start_broadcast()


# ============================================================
# INCORRECT POINT — now with conceptual feedback per A4
# ============================================================

func _on_incorrect_point() -> void:
	GameState.record_point_attempt(str(broadcast_presenter.current_data.get("fallacy", "unknown")), false)
	GameState.record_nudge()
	GameState.reset_streak()
	
	if GameState.settings.sound_enabled and sfx_miss.stream:
		_play_sfx(sfx_miss, 0.7)


func _on_request_nudge(tier: int) -> void:
	broadcast_presenter.show_nudge(tier)
	# NOTE: Tier 3 no longer auto-corrects. It highlights the answer zone
	# but the student must still click it. This preserves minimal agency.
	# To fully bypass, a "Show Answer" button would need to be explicitly added
	# — which we leave as a future enhancement for accessibility settings.


func _on_lens_requested() -> void:
	GameState.record_nudge()


# ============================================================
# HIT-STOP + CAMERA SHAKE
# ============================================================

func _hit_stop(duration: float) -> void:
	var prev_scale = Engine.time_scale
	Engine.time_scale = 0.0
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = prev_scale
	# Defensive: ensure time_scale is always restored even if await is interrupted
	if Engine.time_scale == 0.0:
		Engine.time_scale = prev_scale


func _camera_shake(intensity: float) -> void:
	shake_intensity = intensity
	# Shake decays automatically in _process


# ============================================================
# SUMMARY
# ============================================================

func _update_summary() -> void:
	summary_container.update_results(
		GameState.clarity,
		GameState.total_broadcasts,
		GameState.best_streak,
		GameState.nudge_count,
		GameState.gallery_fallacies,
		GameState.gallery_biases
	)


func _on_play_again_pressed() -> void:
	GameState.reset_run()
	is_processing_correct = false
	_show_screen(GameState.GameScreen.SESSION)


func _on_title_return_pressed() -> void:
	_show_screen(GameState.GameScreen.TITLE)


# ============================================================
# AUDIO
# ============================================================

func _start_music() -> void:
	if GameState.settings.sound_enabled and music.stream:
		music.play()


func _play_sfx(player: AudioStreamPlayer, pitch: float = 1.0) -> void:
	player.pitch_scale = pitch
	player.play()
