shader_type canvas_item;

uniform float flash_intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// Pure white overlay with alpha controlled by flash_intensity
	// Uses a quadratic curve for more natural fade-out
	float alpha = flash_intensity * flash_intensity;
	COLOR = vec4(1.0, 1.0, 1.0, alpha);
}
