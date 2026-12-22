extends TextureRect

## How many seconds the sky takes to drift through one full loop.
@export_range(10.0, 600.0, 1.0, "or_greater") var loop_seconds: float = 120.0

var _scroll: float = 0.0


func _process(delta: float) -> void:
	# Wrapped to 0-1 here instead of using the shader's TIME, which resets every
	# hour and would make the sky jump.
	_scroll = fposmod(_scroll + delta / loop_seconds, 1.0)
	(material as ShaderMaterial).set_shader_parameter("scroll", _scroll)
