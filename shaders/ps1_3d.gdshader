shader_type spatial;
render_mode diffuse_lambert, vertex_lighting, shadows_disabled;

uniform sampler2D albedo_texture : filter_nearest;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float jitter : hint_range(0.0, 1.0) = 0.5;

void vertex() {
	// Snap de vértices a una cuadrícula virtual en espacio de pantalla
	float snap_scale = 120.0 - (jitter * 80.0);
	vec4 clip_position = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	vec3 ndc_position = clip_position.xyz / clip_position.w;
	
	ndc_position.xy = round(ndc_position.xy * snap_scale) / snap_scale;
	clip_position.xyz = ndc_position * clip_position.w;
	
	POSITION = clip_position;
}

void fragment() {
	vec4 tex_color = texture(albedo_texture, UV);
	ALBEDO = tex_color.rgb * albedo_color.rgb;
}
