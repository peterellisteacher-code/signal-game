extends ColorRect
## Full-screen glitch overlay — shader-driven corruption effect that tweens from corrupted to clear

var corruption_amount: float = 0.7
var shader_material: ShaderMaterial


func _ready() -> void:
	color = Color.TRANSPARENT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_shader()


func _setup_shader() -> void:
	shader_material = ShaderMaterial.new()
	var shader = load("res://shaders/glitch.gdshader")
	if shader:
		shader_material.shader = shader
		shader_material.set_shader_parameter("corruption", corruption_amount)
		shader_material.set_shader_parameter("shatter_amount", 0.0)
		material = shader_material


func set_corruption(value: float) -> void:
	corruption_amount = clamp(value, 0.0, 1.0)
	if shader_material:
		shader_material.set_shader_parameter("corruption", corruption_amount)


func shatter_pulse() -> void:
	# Brief shatter pulse — spikes corruption then fades
	if shader_material and not GameState.settings.reduced_motion:
		shader_material.set_shader_parameter("shatter_amount", 1.0)
		var tween = create_tween()
		tween.tween_method(
			func(v): shader_material.set_shader_parameter("shatter_amount", v),
			1.0, 0.0, 0.3
		)


func _process(_delta: float) -> void:
	if not shader_material:
		return
	if GameState.settings.reduced_motion:
		shader_material.set_shader_parameter("time_offset", 0.0)
		return
	# Subtle continuous jitter when corrupted
	if corruption_amount > 0.01:
		var jitter = sin(Time.get_ticks_msec() * 0.01) * 0.02 * corruption_amount
		shader_material.set_shader_parameter("time_offset", jitter)
