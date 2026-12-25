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
uniform vec2 origin = vec2(0.5);     // where it opens from, 0..1 of the screen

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
	float t = age * 0.016;
	// it rises out of the dark while the space opens
	float rise = 0.10 * (1.0 - smoothstep(0.0, 40.0, age));
	vec2 uv = UV + vec2(0.0, -rise);
	float water = step(SHORE, UV.y);
	float depth = max(UV.y - SHORE, 0.0);
	vec2 mirror = vec2(uv.x + sin(UV.y * 210.0 - t * 9.0) * 0.0035 * (1.0 + depth * 14.0), 2.0 * SHORE - uv.y - rise * 2.0);
	vec3 col = mix(texture(art, uv).rgb, texture(art, mirror).rgb * vec3(0.50, 0.34, 0.36), water);
	col += vec3(0.30, 0.03, 0.03) * water * smoothstep(0.62, 0.9, noise(vec2(UV.x * 26.0, UV.y * 170.0 - t * 3.0)));

	float cold = smoothstep(0.02, 0.20, col.g - col.r);
	col *= 1.0 + cold * (0.35 * sin(age * 0.23 + floor(UV.x * 9.0) * 2.1) + 0.25);

	float fog = fbm(vec2(UV.x * 3.2 - t * 0.7, UV.y * 5.5 + t * 0.15));
	float low = smoothstep(0.25, SHORE, UV.y) * (1.0 - water * 0.5);
	col = mix(col, FOG, smoothstep(0.38, 0.85, fog) * low * 0.62);

	vec2 cell = vec2(UV.x * 34.0, UV.y * 20.0 + t * 2.2);
	float ember = step(0.93, hash(floor(cell))) * smoothstep(0.16, 0.0, length(fract(cell) - 0.5));
	col += vec3(1.0, 0.38, 0.12) * ember;
	vec2 q = (UV - 0.5) * vec2(ASPECT, 1.0);
	col *= 1.0 - smoothstep(0.45, 1.05, length(q)) * 0.7;

	float d = length((UV - origin) * vec2(ASPECT, 1.0));
	float open = age * 0.075 - 0.02 + (fbm(q * 7.0) - 0.5) * 0.16;
	float inside = smoothstep(0.0, 0.012, open - d);
	col = mix(vec3(1.0, 0.25, 0.2), col, smoothstep(0.0, 0.05, open - d));
	COLOR = vec4(col, inside * left);
}
