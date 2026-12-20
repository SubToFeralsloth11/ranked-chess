shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Soft contact shadow under each piece so pieces feel planted on the board.

uniform float strength = 0.55;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 1.6) * strength;
	ALBEDO = vec3(0.0);
	ALPHA = a;
}
