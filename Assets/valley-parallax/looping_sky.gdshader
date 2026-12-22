shader_type canvas_item;

// Scrolls the texture sideways forever. The picture's left and right edges
// don't match, so its last part is faded into its first part to hide the join.

// Position in the loop, 0 to 1. Driven by looping_sky.gd.
uniform float scroll = 0.0;
// How much of the picture is used for the fade.
uniform float blend_width : hint_range(0.05, 0.5) = 0.25;

void fragment() {
	float period = 1.0 - blend_width;
	float x = mod(UV.x + scroll * period, period);
	// textureLod avoids a thin line where x wraps around.
	vec4 start_part = textureLod(TEXTURE, vec2(x, UV.y), 0.0);
	vec4 end_part = textureLod(TEXTURE, vec2(min(x + period, 1.0), UV.y), 0.0);
	COLOR = mix(end_part, start_part, smoothstep(0.0, blend_width, x));
}
