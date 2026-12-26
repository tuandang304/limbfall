// PROTOTYPE - NOT FOR PRODUCTION
// Question: is crippling limbs, then knocking someone off the stage, fun?
// Date: 2026-12-27
// Shows the still picture of the blade field (blade_field.gd) inside the circle: it rises out of
// white, the cords sway, dust drifts across. One texture read and two noise lookups per pixel.
shader_type canvas_item;

uniform sampler2D art : filter_linear, repeat_disable;
uniform float age = 0.0;             // frames since it opened
uniform float left : hint_range(0.0, 1.0) = 1.0;  // 1 open, 0 gone
uniform vec2 origin = vec2(0.5);     // the middle of the circle, 0..1 of the screen
uniform float radius = 0.5;          // of the circle, in screen heights
uniform vec2 cut_at = vec2(0.5);     // a second space presses on this one along a line through here,
uniform vec2 cut_way = vec2(0.0);    // on this side; zero = there is none
uniform float grow = 24.0;           // frames until it has its full size, as in World.grown()
uniform float strain = 0.0;          // 0..1, how close both are to breaking

const float ASPECT = 16.0 / 9.0;
const float FLOOR = 0.582;           // the stage, as in blade_field.gd

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 g = (UV - origin) * vec2(ASPECT, 1.0);
	float grown = 1.0 - pow(1.0 - min(age / grow, 1.0), 2.0);
	float inside = radius * grown + (noise(g * 9.0 + age * 0.05) - 0.5) * 0.012 - length(g);
	float front = 1.0;
	if (dot(cut_way, cut_way) > 0.0) {
		front = (noise(g * 15.0 + floor(age / 3.0) * 1.7) - 0.5) * 0.07 - dot((UV - cut_at) * vec2(ASPECT, 1.0), cut_way);
		inside = min(inside, front);
	}
	if (inside <= 0.0) {
		discard;
	}
	vec2 at = g / radius * 0.5 + 0.5;
	float t = age * 0.016;
	float above = 1.0 - smoothstep(0.1, 0.42, at.y);
	float rise = pow(1.0 - min(age / 44.0, 1.0), 3.0) * 0.4;  // stone and steel push up out of the ground
	at.y -= rise * step(0.35, at.y);
	at.x += sin(t * 1.3 + at.y * 9.0) * 0.004 * above;
	vec3 col = texture(art, at).rgb;
	col *= mix(1.0, 0.74, smoothstep(0.30, 0.52, at.y));  // darker behind the fighters, so they stand out
	col *= vec3(0.93, 0.95, 1.05);

	float dust = noise(vec2(at.x * 5.0 - t * 0.5, at.y * 8.0 + t * 0.1));
	col = mix(col, vec3(0.62, 0.64, 0.72), smoothstep(0.55, 0.95, dust) * 0.45 * smoothstep(0.3, FLOOR, at.y));
	vec2 cell = vec2(at.x * 26.0 + t * 0.8, at.y * 26.0 - t * 1.1);
	float ash = step(0.95, hash(floor(cell))) * smoothstep(0.16, 0.0, length(fract(cell) - 0.5));
	col += vec3(0.8, 0.85, 1.0) * ash;
	col = mix(vec3(1.0), col, smoothstep(0.0, 26.0, age));
	col *= 1.0 - smoothstep(0.7, 1.0, length(g) / radius) * 0.35;
	// black cracks run away from where the two press on each other
	vec2 along = vec2(dot(g, cut_way) * 7.0, dot(g, vec2(-cut_way.y, cut_way.x)) * 24.0);
	float vein = min(abs(noise(along + 4.0) - 0.5), abs(noise(along * 1.9 + 9.0) - 0.5) * 1.4);
	col = mix(col, vec3(0.01, 0.0, 0.02), (1.0 - smoothstep(0.03, 0.06, vein)) * step(0.001, strain) * smoothstep(0.75 * strain + 0.02, 0.75 * strain - 0.08, front));
	col += vec3(0.55, 0.6, 1.0) * exp(-inside * 38.0) * 0.35;
	col = mix(vec3(1.0), col, smoothstep(0.0, 0.007, inside));
	COLOR = vec4(col, smoothstep(0.0, 0.003, inside) * left);
}
