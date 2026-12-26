// PROTOTYPE - NOT FOR PRODUCTION
// Question: is crippling limbs, then knocking someone off the stage, fun?
// Date: 2026-12-25
// Bends the picture in a ring that runs outward from a great blast. Compatibility renderer,
// 2D. It copies the screen, so its node is hidden unless a wave is running.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 waves[3];  // x, y (0..1 of the screen), radius (1 = its height), strength

void fragment() {
	vec2 shift = vec2(0.0);
	float fringe = 0.0;
	for (int i = 0; i < 3; i++) {
		if (waves[i].w == 0.0) { continue; }
		vec2 d = (UV - waves[i].xy) * vec2(16.0 / 9.0, 1.0);
		float off = (length(d) - waves[i].z) / 0.052;
		float bump = exp(-off * off) * waves[i].w;
		shift += normalize(d + vec2(0.0001)) * bump * vec2(9.0 / 16.0, 1.0);
		fringe += bump;
	}
	shift = clamp(shift, vec2(-0.022), vec2(0.022));
	vec2 at = SCREEN_UV - shift;
	vec3 col = texture(screen, at).rgb;
	col.r = texture(screen, at - shift * 0.35).r;
	col.b = texture(screen, at + shift * 0.35).b;
	COLOR = vec4(col * (1.0 + fringe * 4.0), 1.0);
}
