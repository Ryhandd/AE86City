shader_type spatial;
render_mode unshaded, cull_disabled;

// Kota ini cuma diterangi langit, jadi cahayanya hanya bergantung pada arah hadap permukaan.
// Dihitung per titik sudut, bukan per piksel, supaya ringan di HP dan laptop kentang.
// Warna langitnya diisi cahaya.gd sesuai jam. Nilai awal di bawah = siang.

uniform vec4 albedo : hint_color = vec4(1.0);
uniform vec4 emisi : hint_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float kuat_emisi = 0.0;
uniform float pakai_warna = 1.0;
// Khusus mobil NPC: x = lampu rem, y = sein kiri, z = sein kanan, w = lampu depan.
// Bagian lampunya dikenali dari alpha warna titik (lihat "impor mobil npc.gd" dan "impor kota.gd").
uniform vec4 lampu = vec4(0.0);
uniform vec3 dinding = vec3(1.0); // rona gedung, beda tiap kota

uniform vec3 atas = vec3(0.631, 0.804, 0.906);
uniform vec3 samping = vec3(0.523, 0.659, 0.745);
uniform vec3 bawah = vec3(0.232, 0.357, 0.447);
uniform vec3 matahari = vec3(0.0); // cahaya matahari rendah, cuma pagi dan sore
uniform vec3 arah_matahari = vec3(0.0, 1.0, 0.0);
uniform float remang = 0.0; // cahaya lampu jalan di dekat tanah, 0 = siang

varying vec3 hasil;
/*MALAM_ATAS*/

const vec3 PANTUL = vec3(0.011, 0.014, 0.015);
const vec3 LAMPU_JALAN = vec3(1.0, 0.74, 0.42);

vec3 langit(float y) {
	if (y > 0.0) {
		return mix(samping, atas, 1.0 - (1.0 - y) * (1.0 - y));
	}
	return mix(samping, bawah, pow(-y, 1.3));
}

void vertex() {
	vec3 arah = normalize((WORLD_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 dunia = (WORLD_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Dilihat dari belakang? Dihitung dari letak kamera, bukan FRONT_FACING, karena di sebagian
	// perangkat Android nilainya terbalik (jalan jadi gelap, langit-langit mobil jadi terang).
	arah = dot(arah, CAMERA_MATRIX[3].xyz - dunia) < 0.0 ? -arah : arah;
	float y = clamp(arah.y, -1.0, 1.0);
	vec3 warna = albedo.rgb * mix(vec3(1.0), COLOR.rgb, pakai_warna);
	float k = mix(1.0, COLOR.a, pakai_warna);
	if (k > 0.92 && k < 0.98) {
		warna *= dinding;
	}
	float nyala = k > 0.9 ? 0.0 : (k > 0.7 ? lampu.x : (k > 0.5 ? lampu.y : (k > 0.3 ? lampu.z : (k > 0.15 ? lampu.w : 0.75))));
	vec3 terang = langit(y) + nyala + matahari * max(dot(arah, arah_matahari), 0.0) + LAMPU_JALAN * remang * exp(-max(dunia.y - 0.5, 0.0) * 0.045);
	hasil = warna * terang + PANTUL * (samping.g * 1.5) + emisi.rgb * kuat_emisi;
	/*MALAM_TITIK*/
}

void fragment() {
	ALBEDO = hasil;
	/*MALAM_PIKSEL*/
}
