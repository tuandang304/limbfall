// PROTOTYPE - NOT FOR PRODUCTION
// Question: is crippling limbs, then knocking someone off the stage, fun?
// Date: 2026-12-25
// Crisp pixel art that still slides and zooms smoothly: blends only on texel borders.
shader_type canvas_item;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	vec2 seam = floor(px + 0.5);
	px = seam + clamp((px - seam) / max(fwidth(px), vec2(0.0001)), -0.5, 0.5);
	COLOR = texture(TEXTURE, px * TEXTURE_PIXEL_SIZE) * tint;
}
