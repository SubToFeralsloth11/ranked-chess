shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
// Legal-move marker: filled dot for quiet moves, ring for captures.

uniform vec4 color : source_color = vec4(0.1, 0.1, 0.1, 0.38);
uniform float ring = 0.0;
uniform float glow = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a;
	if (ring > 0.5) {
		a = smoothstep(0.98, 0.92, d) * smoothstep(0.72, 0.78, d);
	} else {
		a = smoothstep(0.42, 0.36, d);
	}
	ALBEDO = color.rgb + vec3(glow * 0.25);
	ALPHA = a * (color.a + glow * 0.25);
}
