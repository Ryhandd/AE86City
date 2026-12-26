shader_type spatial;
render_mode unshaded, cull_disabled;

// Kota ini cuma diterangi langit, jadi cahayanya hanya bergantung pada arah hadap permukaan.
// Dihitung per titik sudut, bukan per piksel, supaya ringan di HP dan laptop kentang.
// Angkanya diukur dari hasil bahan bawaan Godot dengan langit di default_env.tres.

uniform vec4 albedo : hint_color = vec4(1.0);
uniform vec4 emisi : hint_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float kuat_emisi = 0.0;
uniform float pakai_warna = 1.0;

varying vec3 depan;
varying vec3 belakang;

const vec3 ATAS = vec3(0.631, 0.804, 0.906);
const vec3 SAMPING = vec3(0.523, 0.659, 0.745);
const vec3 BAWAH = vec3(0.232, 0.357, 0.447);
const vec3 PANTUL = vec3(0.011, 0.014, 0.015);

vec3 langit(float y) {
	if (y > 0.0) {
		return mix(SAMPING, ATAS, 1.0 - (1.0 - y) * (1.0 - y));
	}
	return mix(SAMPING, BAWAH, pow(-y, 1.3));
}

void vertex() {
	float y = clamp(normalize((WORLD_MATRIX * vec4(NORMAL, 0.0)).xyz).y, -1.0, 1.0);
	vec3 warna = albedo.rgb * mix(vec3(1.0), COLOR.rgb, pakai_warna);
	vec3 tambah = PANTUL + emisi.rgb * kuat_emisi;
	depan = warna * langit(y) + tambah;
	belakang = warna * langit(-y) + tambah;
}

void fragment() {
	ALBEDO = FRONT_FACING ? depan : belakang;
}
