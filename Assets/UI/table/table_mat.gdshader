shader_type canvas_item;
// A woven table mat. It fills the node from left to right; at the top and bottom
// SHADOW_ROOM pixels are kept free for its shadow, so resize the node to resize the mat.

const float SHADOW_ROOM = 32.0;

uniform vec4 cloth_color : source_color = vec4(0.13, 0.21, 0.42, 1.0);
uniform vec4 trim_color : source_color = vec4(0.8, 0.7, 0.44, 1.0);
uniform float pattern_strength : hint_range(0.0, 0.5) = 0.18;
uniform float pattern_size : hint_range(10.0, 150.0) = 44.0;
uniform float shadow_strength : hint_range(0.0, 1.0) = 0.65;

varying vec2 pixel;

float hash(vec2 p) {
	p = floor(p + 0.5);
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloudy_noise(vec2 p) {
	float value = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 4; i++) {
		value += weight * noise(p);
		p = p * 2.03 + 17.0;
		weight *= 0.5;
	}
	return value;
}

void vertex() {
	pixel = VERTEX;
}

void fragment() {
	vec2 size = pixel / UV;
	vec2 p = pixel - size * 0.5;  // pixels from the middle of the mat
	float half_height = size.y * 0.5 - SHADOW_ROOM;
	float d = half_height - abs(p.y);  // pixels from the nearest edge, positive on the mat
	float shadow = smoothstep(-13.0, 6.0, half_height - abs(p.y - 6.0)) * shadow_strength;

	// diamonds woven into the cloth
	vec2 g = p / pattern_size;
	vec2 diagonal = vec2(g.x + g.y, g.x - g.y) * 0.5;
	vec2 to_line = abs(fract(diagonal + 0.5) - 0.5);
	vec2 to_dot = abs(fract(diagonal) - 0.5);
	float lines = smoothstep(0.035, 0.015, min(to_line.x, to_line.y));
	float dots = smoothstep(0.11, 0.09, max(to_dot.x, to_dot.y));
	vec3 color = cloth_color.rgb * (1.0 + pattern_strength * max(lines, dots));

	// scalloped trim, like the border on the card backs
	float band = 4.0 + 3.0 * abs(sin(p.x * 0.19635));
	color = mix(color, trim_color.rgb, smoothstep(band + 0.7, band - 0.7, d));
	color *= 1.0 - 0.32 * smoothstep(1.2, 0.2, abs(d - band - 0.8));

	// threads, uneven dye and a rounded hem
	float thread = 0.5 * noise(p * vec2(0.12, 1.3)) + 0.5 * noise(p * vec2(1.3, 0.12) + 90.0);
	color *= 0.8 + 0.4 * thread;
	color *= 0.86 + 0.28 * cloudy_noise(p * 0.012 + 200.0);
	color *= mix(0.55, 1.0, smoothstep(0.0, 2.5, d));

	// the same light as on the table
	vec2 from_middle = (SCREEN_UV - 0.5) * vec2(1.0, 0.95);
	color *= mix(0.5, 1.15, smoothstep(0.78, 0.05, length(from_middle)));

	float on_mat = smoothstep(-0.6, 0.6, d);
	float alpha = on_mat + shadow * (1.0 - on_mat);
	COLOR = vec4(color * on_mat / max(alpha, 0.001), alpha);
}
