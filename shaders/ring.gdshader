shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// Expanding soft ring (landing dust, capture shockwave). progress 0..1.

uniform vec4 color : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float progress = 0.0;
uniform float width = 0.12;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float radius = mix(0.25, 0.95, progress);
	float ring = 1.0 - smoothstep(0.0, width, abs(d - radius));
	float fade = (1.0 - progress) * (1.0 - progress);
	ALBEDO = color.rgb;
	ALPHA = ring * fade * color.a;
	ALBEDO *= ALPHA;
}
