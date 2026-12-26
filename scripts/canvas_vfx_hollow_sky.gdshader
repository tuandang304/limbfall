// PROTOTYPE - NOT FOR PRODUCTION
// Question: is crippling limbs, then knocking someone off the stage, fun?
// Date: 2026-12-25
// The space Gozo's super opens: a black hole like an eye, an ivory ring, pale blue
// nebula wound around it, and white ink torn across the front. Drawn at 640x360 into a
// SubViewport for the Compatibility renderer; five noise lookups of 4 octaves per pixel.
shader_type canvas_item;

uniform float age = 0.0;             // frames since it opened
uniform float left : hint_range(0.0, 1.0) = 1.0;  // 1 open, 0 gone
uniform vec2 origin = vec2(0.5);     // the middle of the circle, 0..1 of the screen
uniform float radius = 0.5;          // of the circle, in screen heights
uniform vec2 cut_at = vec2(0.5);     // a second space presses on this one along a line through here,
uniform vec2 cut_way = vec2(0.0);    // on this side; zero = there is none
uniform float grow = 24.0;           // frames until it has its full size, as in World.grown()
uniform vec3 tone = vec3(1.0);        // another space of the same make, in another light
uniform float strain = 0.0;          // 0..1, how close both are to breaking

const float ASPECT = 16.0 / 9.0;
const vec2 EYE = vec2(0.0, -0.13);
const float HOLE = 0.205;
const vec3 IVORY = vec3(1.0, 0.965, 0.86);
const vec3 DEEP = vec3(0.004, 0.022, 0.045);
const vec3 TEAL = vec3(0.02, 0.20, 0.27);
const vec3 PALE = vec3(0.60, 0.88, 0.98);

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
	vec2 p = g / radius * 0.56;
	vec2 q = p - EYE;
	float r = length(q);
	float t = age * 0.012;

	// nebula: the closer to the eye, the further it is wound round
	float wind = 0.55 / (r + 0.12) - t;
	vec2 w = mat2(vec2(cos(wind), sin(wind)), vec2(-sin(wind), cos(wind))) * q;
	float cloud = fbm(w * vec2(3.2, 7.5) + 3.0);
	float wisp = fbm(w * vec2(5.0, 15.0) - 7.0);
	float near = smoothstep(0.95, 0.18, r);
	vec3 col = mix(DEEP, TEAL, cloud * (0.35 + near));
	col += PALE * pow(smoothstep(0.42, 0.85, cloud), 1.6) * near * 0.95;
	col += PALE * pow(smoothstep(0.50, 0.80, wisp), 2.0) * near * 0.75;

	// A moving caustic following the twisted cloud layer.
	float arc = abs(length(w * vec2(0.68, 1.65)) - 0.38 - 0.025 * sin(t * 3.0));
	col += vec3(0.19, 0.48, 0.85) * (1.0 - smoothstep(0.0, 0.024, arc)) * wisp;

	// stars
	vec2 cell = floor(p * 95.0);
	float star = step(0.985, hash(cell)) * smoothstep(0.45, 0.0, length(fract(p * 95.0) - 0.5));
	col += star * (0.5 + 0.5 * sin(age * 0.1 + hash(cell + 9.0) * 40.0));

	// the eye: ivory ring with a soft halo, nothing inside but a faint second ring
	float wobble = (noise(vec2(atan(q.y, q.x) * 3.0, t * 4.0)) - 0.5) * 0.006;
	float rim = abs(r - HOLE - wobble);
	col *= smoothstep(HOLE - 0.004, HOLE + 0.004, r);
	col += IVORY * smoothstep(0.0065, 0.001, rim);
	col += IVORY * exp(-rim * 34.0) * 0.55 * step(HOLE, r);
	col += PALE * exp(-abs(r - HOLE * 0.80) * 120.0) * 0.16;

	// white ink thrown out from the middle, thick at the borders of the screen
	float spread = smoothstep(4.0, 26.0, age);
	float a = atan(q.y, q.x);
	vec2 ray = vec2(cos(a), sin(a));
	float blot = fbm(ray * 3.4 + r * 1.3 + 11.0);
	float torn = fbm(p * 11.0 + 21.0);
	float ink = smoothstep(0.615, 0.635, blot * 0.62 + torn * 0.34 + smoothstep(0.24, 0.85, r) * 0.135 - (1.0 - spread) * 0.3);
	vec2 dc = floor(p * 24.0);
	float size = hash(dc + 3.0);
	vec2 off = (vec2(hash(dc + 5.0), hash(dc + 7.0)) - 0.5) * 0.5;  // stays inside its cell
	float drop = step(0.86, hash(dc)) * smoothstep(0.05, 0.0, length(fract(p * 24.0) - 0.5 - off) - size * size * 0.24) * spread;
	ink = max(ink, drop) * smoothstep(HOLE * 1.12, HOLE * 1.35, r);
	col = mix(col, vec3(0.93, 0.98, 1.0) - torn * 0.12, ink * 0.94);

	// black cracks run away from where the two press on each other
	vec2 along = vec2(dot(g, cut_way) * 7.0, dot(g, vec2(-cut_way.y, cut_way.x)) * 24.0);
	float vein = min(abs(noise(along + 4.0) - 0.5), abs(noise(along * 1.9 + 9.0) - 0.5) * 1.4);
	col = mix(col, vec3(0.01, 0.0, 0.02), (1.0 - smoothstep(0.03, 0.06, vein)) * step(0.001, strain) * smoothstep(0.75 * strain + 0.02, 0.75 * strain - 0.08, front));
	col += PALE * exp(-inside * 38.0) * 0.6;
	col *= tone;
	col = mix(vec3(1.0), col, smoothstep(0.0, 0.007, inside));
	COLOR = vec4(col, smoothstep(0.0, 0.003, inside) * left);
}
