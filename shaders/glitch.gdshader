shader_type canvas_item;
// Efek glitch untuk ciri Alomani "mata_glitch" (placeholder sampai ada sprite mata glitch dari Rakan).
// kekuatan 0 = normal, 1 = glitch sesekali, 2 = glitch sering (dipakai di battle).
uniform float kekuatan = 0.0;

varying vec4 warna_modulate;

void vertex() { warna_modulate = COLOR; }

float acak(float x) { return fract(sin(x * 12.9898) * 43758.5453); }

void fragment() {
	float t = floor(TIME * 9.0);
	float ambang = kekuatan >= 2.0 ? 0.45 : 0.82;
	float burst = kekuatan > 0.0 ? step(ambang, acak(t)) : 0.0;
	vec2 uv = UV;
	float pita = floor(uv.y * 22.0);
	uv.x += (acak(pita + t) - 0.5) * 0.08 * burst;
	vec4 c = texture(TEXTURE, uv);
	float r = texture(TEXTURE, uv + vec2(0.015 * burst, 0.0)).r;
	float b = texture(TEXTURE, uv - vec2(0.015 * burst, 0.0)).b;
	COLOR = vec4(mix(c.r, r, burst), c.g, mix(c.b, b, burst), c.a) * warna_modulate;
}
