// PROTOTYPE - NOT FOR PRODUCTION
// Question: is crippling limbs, then knocking someone off the stage, fun?
// Date: 2026-12-26
// Fire in flat bands with bright veins, on the same coarse grid as the fighters. Compatibility renderer, 2D.
// Each quad says what it is in its colour: r = how far it has spread, g = how far burnt out, b = seed,
// a = kind: 1 a normal blast, 0.94 white fire, 0.75 flares off the front hand, 0.5 round the drawing hand, 0.25 a streak.
shader_type canvas_item;

uniform float clock = 0.0;
varying flat vec4 what;
varying vec2 px;

void vertex() {
	what = COLOR;
	px = VERTEX;
}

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
		sum += noise(p) * amp;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p;
		amp *= 0.5;
	}
	return sum / 0.9375;
}

void fragment() {
	float spread = what.r;
	float burnt = what.g;
	vec2 wide = abs(vec2(dFdx(px.x), dFdy(px.y)));
	vec2 per_uv = abs(vec2(dFdx(UV.x), dFdy(UV.y))) / max(wide, vec2(0.0001));  // uv per world pixel
	vec2 grid = per_uv * 2.0;
	vec2 uv = what.a > 0.9 ? (floor(UV / grid) + 0.5) * grid : UV;
	float x = uv.x;
	float y = uv.y * 2.0 - 1.0;
	vec2 s = vec2(what.b * 37.0, what.b * 91.0);
	float t = clock;
	float heat;
	float n;
	if (what.a > 0.9) {
		// the blast: long tongues torn out of the hand, hot along the middle, ragged and darker outside
		float slow = mix(1.0, 0.25, burnt);
		float lift = burnt * burnt * 0.45 * x;
		float yy = y + lift;
		float half_wide = 0.10 * sqrt(clamp(x * 11.0, 0.01, 1.0)) + 0.66 * pow(x, 0.8);  // a point at the hand
		float across = yy / half_wide;                                    // follows the opening of the cone
		vec2 q = vec2(x * 2.3 - t * 3.4 * slow, across * 1.9 * (0.55 + x * 0.6)) + s;
		vec2 warp = vec2(fbm(q * 1.3), fbm(q * 1.3 + 7.3)) - 0.5;
		n = fbm(q * vec2(1.3, 2.0) + warp * 1.9);
		float lick = fbm(vec2(x * 5.0 - t * 5.0 * slow, across * 3.2) + s + warp);  // short flames on the rim
		float side = abs(across) * (1.25 - lick * 0.75);
		float front = spread * 0.95;
		heat = 1.02 - pow(side, 1.7) * 1.0 + (n - 0.5) * 2.3 - x * 0.22;
		heat -= max(abs(across) - 1.05, 0.0) * 3.0;                                // nothing burns far outside the cone
		heat += 0.55 * (1.0 - smoothstep(0.0, 0.5, x)) * (1.0 - min(abs(across), 1.0));       // white hot at the hand
		heat += 0.5 * smoothstep(front - 0.25, front - 0.06, x) * (1.0 - spread);  // the head of it
		heat -= 4.0 * smoothstep(front - 0.18, front + 0.04, x + (0.5 - lick) * 0.45 + y * y * 0.15);
		heat -= burnt * (1.7 + (1.0 - x) * 2.2) + burnt * burnt * 0.9;               // dies from the hand outward
	} else if (what.a > 0.6) {
		// spills off the front of the fist and streams back up and down, never the same shape twice
		vec2 q = vec2(x * 2.4 - t * 0.6, abs(y) * 2.6 - t * 3.0) + s * (y < 0.0 ? 1.0 : 1.7);
		n = fbm(q + (vec2(fbm(q), fbm(q + 4.1)) - 0.5) * 2.2);
		float k = abs(y) / max(spread, 0.05) / (0.75 + 0.5 * noise(vec2(t * 3.0, s.y + sign(y) * 5.0)));
		float spine = 0.40 - 0.40 * k * k + (n - 0.5) * 0.34;
		float thick = 0.36 * (1.0 - 0.75 * min(k, 1.0));
		heat = 0.95 - pow(abs(x - spine) / max(thick, 0.02), 1.5) + (n - 0.5) * 2.2 - smoothstep(0.55, 1.0, k) * 1.6;
		heat += 0.5 * (1.0 - smoothstep(0.0, 0.35, length(vec2(x - 0.3, y * 0.8))));
		heat -= (1.0 - smoothstep(0.0, 0.16, x)) * 1.6;
	} else if (what.a > 0.4) {
		// licks up round the drawing hand and trails behind it
		vec2 q = vec2(x * 2.6 + t * 1.4, y * 2.2 + t * 2.4) + s;
		n = fbm(q + (vec2(fbm(q), fbm(q + 4.1)) - 0.5) * 1.6);
		vec2 d = vec2((x - 0.58) / (x < 0.58 ? 0.55 : 0.26), (y + 0.15) / (y < 0.0 ? 0.75 : 0.4));
		heat = 0.85 - dot(d, d) * 1.4 / max(spread, 0.05) + (n - 0.5) * 2.2;
	} else {
		// the streak drawn between the two hands
		vec2 q = vec2(x * 5.0 + t * 3.0, y * 1.2) + s;
		n = fbm(q + (vec2(fbm(q), fbm(q + 4.1)) - 0.5));
		float body = sin(clamp(x, 0.0, 1.0) * PI);
		heat = 1.1 - abs(y + (n - 0.5) * 0.7) / max(0.55 * body * spread, 0.02) + (n - 0.5) * 0.9;
	}
	vec3 col = vec3(0.36, 0.05, 0.08);
	float alpha = smoothstep(0.02, 0.05, heat) * 0.82;
	if (heat > 0.16) { col = vec3(0.80, 0.14, 0.07); alpha = 0.94; }
	if (heat > 0.36) { col = vec3(0.98, 0.42, 0.09); alpha = 1.0; }
	if (heat > 0.62) { col = vec3(1.0, 0.70, 0.18); }
	if (heat > 0.92) { col = vec3(1.0, 0.89, 0.45); }
	if (heat > 1.30) { col = vec3(1.0, 0.98, 0.84); }
	// veins: the lines along which the fire folds over itself
	float vein = abs(fract(n * 6.0) - 0.5);
	if (heat > 0.5 && heat < 1.3 && vein < 0.075) { col = mix(col, vec3(0.96, 0.44, 0.10), 0.75); }
	if (what.a > 0.9 && what.a < 0.97) {
		float streak = smoothstep(0.10, 0.48, vein);
		col = mix(vec3(0.88, 0.06, 0.10), vec3(1.0, 0.64, 0.18), smoothstep(0.12, 0.74, heat));
		col = mix(col, vec3(1.0, 0.99, 0.94), smoothstep(0.62, 1.25, heat + 0.35 * streak));
		alpha *= (0.48 + 0.42 * streak) * (1.0 - 0.65 * smoothstep(0.0, 0.24, burnt));
	}
	if (what.a > 0.9 && heat < 0.02) {  // smoke, once it burns down
		float smoke = smoothstep(-1.1, 0.0, heat) * smoothstep(0.12, 0.4, burnt) * (1.0 - smoothstep(0.55, 1.0, burnt));
		col = vec3(0.13, 0.08, 0.12);
		alpha = floor(smoke * 4.0) / 4.0 * 0.5;
	}
	COLOR = vec4(col, alpha);
}
