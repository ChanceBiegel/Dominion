shader_type canvas_item;
// Makes the oak planks look like one big dark table, lit from above in the middle.

uniform vec4 wood_tint : source_color = vec4(0.66, 0.56, 0.53, 1.0);
uniform float middle_light : hint_range(0.0, 2.0) = 1.12;
uniform float corner_light : hint_range(0.0, 2.0) = 0.42;

void fragment() {
	vec3 wood = texture(TEXTURE, UV).rgb;
	float grey = dot(wood, vec3(0.3, 0.59, 0.11));
	wood = mix(vec3(grey), wood, 0.9) * wood_tint.rgb;
	vec2 from_middle = (SCREEN_UV - 0.5) * vec2(1.0, 0.95);
	wood *= mix(corner_light, middle_light, smoothstep(0.78, 0.05, length(from_middle)));
	COLOR = vec4(wood, 1.0);
}
