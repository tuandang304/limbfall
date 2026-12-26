// PROTOTYPE - NOT FOR PRODUCTION
// Question: is crippling limbs, then knocking someone off the stage, fun?
// Date: 2026-12-25
// Brings the still picture of the red shrine (shrine.gd) to life: black water that mirrors it,
// red fog, lanterns that flicker, embers. Drawn at 640x360 into a SubViewport for the
// Compatibility renderer; two texture reads and three noise lookups of 4 octaves per pixel.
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
const float SHORE = 0.80;            // where the water begins, 0..1 of the height
const vec3 FOG = vec3(0.42, 0.045, 0.05);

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

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += amp * noise(p);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p;
		amp *= 0.5;
	}
	return sum;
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
	vec2 p = g / radius * 0.75;
	vec2 at = p / vec2(ASPECT, 1.0) + vec2(0.5, 0.67);  // its shore on the floor the caster stands on
	float t = age * 0.016;
	// it rises out of the dark while the space opens
	float rise = 0.10 * (1.0 - smoothstep(0.0, 40.0, age));
	vec2 uv = at + vec2(0.0, -rise);
	float water = step(SHORE, at.y);
	float depth = max(at.y - SHORE, 0.0);
	vec2 mirror = vec2(uv.x + sin(at.y * 210.0 - t * 9.0) * 0.0035 * (1.0 + depth * 14.0), 2.0 * SHORE - uv.y - rise * 2.0);
	vec3 col = mix(texture(art, uv).rgb, texture(art, mirror).rgb * vec3(0.50, 0.34, 0.36), water);
	col += vec3(0.30, 0.03, 0.03) * water * smoothstep(0.62, 0.9, noise(vec2(at.x * 26.0, at.y * 170.0 - t * 3.0)));

	float cold = smoothstep(0.02, 0.20, col.g - col.r);
	col *= 1.0 + cold * (0.35 * sin(age * 0.23 + floor(at.x * 9.0) * 2.1) + 0.25);

	float fog = fbm(vec2(at.x * 3.2 - t * 0.7, at.y * 5.5 + t * 0.15));
	float low = smoothstep(0.25, SHORE, at.y) * (1.0 - water * 0.5);
	col = mix(col, FOG, smoothstep(0.38, 0.85, fog) * low * 0.62);

	vec2 cell = vec2(at.x * 34.0, at.y * 20.0 + t * 2.2);
	float ember = step(0.93, hash(floor(cell))) * smoothstep(0.16, 0.0, length(fract(cell) - 0.5));
	col += vec3(1.0, 0.38, 0.12) * ember;
	vec2 q = p;
	col *= 1.0 - smoothstep(0.45, 1.05, length(q)) * 0.7;

	// Sparse diagonal cuts behind the fighters.
	vec2 rain = vec2(q.x + q.y * 0.56, q.y - age * 0.048) * vec2(16.0, 3.2);
	float cut = (1.0 - smoothstep(0.0, 0.035, abs(fract(rain.x) - 0.5))) * fract(rain.y);
	col += vec3(0.86, 0.19, 0.12) * cut * step(0.74, hash(floor(rain)));
	// black cracks run away from where the two press on each other
	vec2 along = vec2(dot(g, cut_way) * 7.0, dot(g, vec2(-cut_way.y, cut_way.x)) * 24.0);
	float vein = min(abs(noise(along + 4.0) - 0.5), abs(noise(along * 1.9 + 9.0) - 0.5) * 1.4);
	col = mix(col, vec3(0.01, 0.0, 0.02), (1.0 - smoothstep(0.03, 0.06, vein)) * step(0.001, strain) * smoothstep(0.75 * strain + 0.02, 0.75 * strain - 0.08, front));
	col += vec3(1.0, 0.22, 0.16) * exp(-inside * 38.0) * 0.6;
	col = mix(vec3(1.0), col, smoothstep(0.0, 0.007, inside));
	COLOR = vec4(col, smoothstep(0.0, 0.003, inside) * left);
}
