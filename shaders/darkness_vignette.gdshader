shader_type canvas_item;

uniform float darkness_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float wobble_intensity : hint_range(0.0, 1.0) = 0.0;

float rand(vec2 co) {
	return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	
	// Vignette calculation — circle from center that closes in
	vec2 center = uv - vec2(0.5);
	float dist = length(center);
	
	// The vignette radius shrinks as darkness_intensity increases
	// At 0.0 intensity: radius = 1.0 (no vignette)
	// At 1.0 intensity: radius = 0.05 (nearly full blackout)
	float vignette_radius = mix(1.0, 0.05, darkness_intensity);
	float vignette_softness = mix(0.5, 0.02, darkness_intensity);
	
	float vignette = smoothstep(vignette_radius, vignette_radius - vignette_softness, dist);
	float darkness = 1.0 - vignette;
	
	// Screen distortion wobble at high stress
	float wobble = 0.0;
	if (wobble_intensity > 0.0) {
		wobble = sin(uv.y * 50.0 + TIME * 8.0) * wobble_intensity * 0.01;
		wobble += (rand(uv + TIME * 0.1) - 0.5) * wobble_intensity * 0.03;
	}
	
	// Pulsating effect at high darkness
	float pulse = 0.0;
	if (darkness_intensity > 0.5) {
		pulse = sin(TIME * 3.0) * (darkness_intensity - 0.5) * 0.15;
	}
	
	float final_darkness = clamp(darkness + pulse, 0.0, 0.95);
	
	COLOR = vec4(0.0, 0.0, 0.0, final_darkness);
}
