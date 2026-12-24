shader_type canvas_item;

uniform float zoom : hint_range(0.5, 3.0) = 1.0;
uniform vec2 pan_offset = vec2(0.0, 0.0);
uniform float sepia_strength : hint_range(0.0, 1.0) = 0.88;
uniform float halftone_density : hint_range(16.0, 120.0) = 48.0;
uniform float halftone_strength : hint_range(0.0, 0.5) = 0.22;
uniform vec4 border_color : source_color = vec4(0.47, 0.21, 0.06, 1.0);

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered);
	if (dist > 0.5) {
		discard;
	}

	vec2 sample_uv = (centered / max(zoom, 0.2)) + vec2(0.5) + pan_offset;
	vec4 src = texture(TEXTURE, clamp(sample_uv, vec2(0.0), vec2(1.0)));

	// 1956 (2499) warm sepia grade
	float luma = dot(src.rgb, vec3(0.299, 0.587, 0.114));
	vec3 sepia = vec3(
		min(1.0, luma * 1.12 + 0.08),
		min(1.0, luma * 0.94 + 0.03),
		min(1.0, luma * 0.72)
	);
	vec3 graded = mix(src.rgb, sepia, sepia_strength);

	// Vintage newspaper halftone dots
	vec2 cell = fract(UV * halftone_density) - vec2(0.5);
	float dot_dist = length(cell);
	float dot_radius = mix(0.44, 0.10, clamp(luma, 0.0, 1.0));
	float dot_mask = smoothstep(dot_radius, dot_radius + 0.06, dot_dist);
	graded = mix(graded * (1.0 - halftone_strength), graded, dot_mask);

	// Crisp circular 2499 frame border
	if (dist > 0.465) {
		COLOR = border_color;
	} else {
		COLOR = vec4(graded, src.a);
	}
}
