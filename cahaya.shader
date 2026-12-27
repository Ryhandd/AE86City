shader_type spatial;
render_mode unshaded, cull_disabled;

// Kota ini cuma diterangi langit, jadi cahayanya hanya bergantung pada arah hadap permukaan.
// Dihitung per titik sudut, bukan per piksel, supaya ringan di HP dan laptop kentang.
// Angkanya diukur dari hasil bahan bawaan Godot dengan langit di default_env.tres.

uniform vec4 albedo : hint_color = vec4(1.0);
uniform vec4 emisi : hint_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float kuat_emisi = 0.0;
uniform float pakai_warna = 1.0;
// Khusus mobil NPC: x = lampu rem, y = sein kiri, z = sein kanan, w = lampu depan.
// Bagian lampunya dikenali dari alpha warna titik (lihat "impor mobil npc.gd").
uniform vec4 lampu = vec4(0.0);

varying vec3 hasil;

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
	vec3 arah = normalize((WORLD_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Dilihat dari belakang? Dihitung dari letak kamera, bukan FRONT_FACING, karena di sebagian
	// perangkat Android nilainya terbalik (jalan jadi gelap, langit-langit mobil jadi terang).
	vec3 ke_kamera = CAMERA_MATRIX[3].xyz - (WORLD_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float y = clamp(dot(arah, ke_kamera) < 0.0 ? -arah.y : arah.y, -1.0, 1.0);
	vec3 warna = albedo.rgb * mix(vec3(1.0), COLOR.rgb, pakai_warna);
	float k = COLOR.a;
	float nyala = k > 0.9 ? 0.0 : (k > 0.7 ? lampu.x : (k > 0.5 ? lampu.y : (k > 0.3 ? lampu.z : lampu.w)));
	hasil = warna * (langit(y) + nyala) + PANTUL + emisi.rgb * kuat_emisi;
}

void fragment() {
	ALBEDO = hasil;
}
