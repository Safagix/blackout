shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float scanline_count : hint_range(100.0, 480.0) = 240.0;
uniform float grain_amount : hint_range(0.0, 0.1) = 0.05;
uniform float color_depth : hint_range(4.0, 32.0) = 16.0; // 16 niveles por canal emula color retro

float rand(vec2 co) {
	return fract(sin(dot(co.xy ,vec2(12.9898,78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	
	// Aberración cromática sutil
	float shift = 0.002;
	vec3 color;
	color.r = texture(screen_texture, vec2(uv.x + shift, uv.y)).r;
	color.g = texture(screen_texture, uv).g;
	color.b = texture(screen_texture, vec2(uv.x - shift, uv.y)).b;
	
	// Scanlines analógicas
	float scanline = sin(uv.y * scanline_count * 3.14159) * 0.15;
	color -= vec3(scanline);
	
	// Ruido analógico/Granulado
	float noise = (rand(uv + TIME) - 0.5) * grain_amount;
	color += vec3(noise);
	
	// Posterización (Reducción de color tipo PSX)
	color.rgb = round(color.rgb * color_depth) / color_depth;
	
	COLOR = vec4(color, 1.0);
}
