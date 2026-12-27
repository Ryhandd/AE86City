shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Bidang cahaya lampu jalan dan lampu depan mobil NPC. UV (0, 0) = tengah yang paling terang.

uniform vec4 warna : hint_color = vec4(1.0, 0.72, 0.4, 1.0);
uniform float kuat = 0.0;

void fragment() {
	float d = clamp(1.0 - dot(UV, UV), 0.0, 1.0);
	ALBEDO = warna.rgb;
	ALPHA = d * d * kuat * 0.55;
}
