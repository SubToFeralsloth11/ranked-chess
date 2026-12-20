shader_type spatial;
// Chessboard surface: per-square texture variation, bevel lines, and all
// square highlights (last move, selection, hover, check, hint) in one pass.

uniform sampler2D light_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dark_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D emit_tex : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float emit_strength = 0.0;
uniform vec3 edge_color = vec3(0.0);
uniform float edge_strength = 0.0;
uniform float rough = 0.4;
uniform int last_a = -1;
uniform int last_b = -1;
uniform int sel = -1;
uniform int hover = -1;
uniform int check_sq = -1;
uniform int hint_a = -1;
uniform int hint_b = -1;
uniform float check_pulse = 0.0;
uniform float sel_pulse = 0.0;
uniform vec3 last_color = vec3(1.0, 0.86, 0.32);
uniform vec3 sel_color = vec3(0.45, 0.95, 0.6);
uniform vec3 hint_color = vec3(0.35, 0.7, 1.0);

varying vec2 bpos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	bpos = vec2(VERTEX.x + 4.0, 4.0 - VERTEX.z);
}

void fragment() {
	vec2 cell = floor(clamp(bpos, vec2(0.0), vec2(7.999)));
	vec2 local = bpos - cell;
	int f = int(cell.x);
	int r = int(cell.y);
	int s = r * 8 + f;
	bool dark = ((f + r) % 2) == 0;
	vec2 off = vec2(hash12(cell + 3.1), hash12(cell + 7.7));
	vec2 tuv = local * 0.25 + off;
	if (hash12(cell + 11.0) > 0.5) {
		tuv = vec2(1.0 - local.x, local.y) * 0.25 + off;
	}
	vec3 col = dark ? texture(dark_tex, tuv).rgb : texture(light_tex, tuv).rgb;
	vec3 emit = dark ? texture(emit_tex, tuv).rgb * emit_strength : vec3(0.0);

	// Tiny bevel between squares.
	float e = min(min(local.x, 1.0 - local.x), min(local.y, 1.0 - local.y));
	float bevel = smoothstep(0.0, 0.018, e);
	col *= mix(0.78, 1.0, bevel);
	emit += edge_color * edge_strength * (1.0 - smoothstep(0.0, 0.03, e));

	float inner = 1.0 - smoothstep(0.03, 0.09, e);
	if (s == last_a || s == last_b) {
		col = mix(col, last_color, 0.38);
	}
	if (s == hint_a || s == hint_b) {
		col = mix(col, hint_color, 0.45);
		emit += hint_color * 0.15;
	}
	if (s == sel) {
		col = mix(col, sel_color, 0.42 + 0.08 * sel_pulse);
		emit += sel_color * 0.08;
	}
	if (s == hover) {
		col = mix(col, vec3(1.0), inner * 0.75);
		emit += vec3(1.0) * inner * 0.25;
	}
	if (s == check_sq) {
		float d = length(local - 0.5);
		float g = 1.0 - smoothstep(0.0, 0.62, d);
		vec3 red = vec3(1.0, 0.12, 0.08);
		col = mix(col, red, g * (0.65 + 0.25 * check_pulse));
		emit += red * g * (0.35 + 0.45 * check_pulse);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	EMISSION = emit;
}
