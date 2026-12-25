// PROTOTYPE - NOT FOR PRODUCTION
// Question: is crippling limbs, then knocking someone off the stage, fun?
// Date: 2026-12-25
// The space Gozo's super opens: a black hole like an eye, an ivory ring, pale blue
// nebula wound around it, and white ink torn across the front. Drawn at 640x360 into a
// SubViewport for the Compatibility renderer; five noise lookups of 4 octaves per pixel.
shader_type canvas_item;

uniform float age = 0.0;             // frames since it opened
uniform float left : hint_range(0.0, 1.0) = 1.0;  // 1 open, 0 gone
uniform vec2 origin = vec2(0.5);     // where it opens from, 0..1 of the screen

const float ASPECT = 16.0 / 9.0;
const vec2 EYE = vec2(0.0, -0.09);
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
	vec2 p = (UV - 0.5) * vec2(ASPECT, 1.0);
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

	// it opens as a torn circle around the caster
	float d = length((UV - origin) * vec2(ASPECT, 1.0));
	float open = age * 0.075 - 0.02 + (fbm(p * 7.0) - 0.5) * 0.16;
	float inside = smoothstep(0.0, 0.012, open - d);
	col = mix(vec3(1.0), col, smoothstep(0.0, 0.05, open - d));
	COLOR = vec4(col, inside * left);
}
