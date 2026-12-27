shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always;

// Kubah langit yang selalu berada di belakang semua benda. Warnanya diisi cahaya.gd sesuai jam.

uniform vec3 zenit = vec3(0.36, 0.63, 0.86);
uniform vec3 cakrawala = vec3(0.82, 0.92, 0.98);
uniform vec3 tanah = vec3(0.196, 0.337, 0.439);
uniform vec3 bola = vec3(1.0);
uniform vec3 arah_matahari = vec3(0.0, 1.0, 0.0);
uniform float bintang = 0.0;

varying vec3 arah;

void vertex() {
	arah = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(INV_CAMERA_MATRIX) * VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.99999;
}

void fragment() {
	vec3 d = normalize(arah);
	vec3 warna = d.y > 0.0 ? mix(cakrawala, zenit, pow(d.y, 0.55)) : mix(cakrawala, tanah, min(1.0, -d.y * 9.0));
	float ke = dot(d, arah_matahari);
	warna += bola * (smoothstep(0.9982, 0.9988, ke) + pow(max(ke, 0.0), 60.0) * 0.18) * step(0.0, d.y);
	if (bintang > 0.0 && d.y > 0.02) {
		vec2 p = d.xz / (d.y + 0.35) * 42.0;
		vec2 petak = floor(p);
		float acak = fract(sin(dot(petak, vec2(12.9898, 78.233))) * 43758.5453);
		float titik = smoothstep(0.16, 0.05, length(fract(p) - vec2(0.3 + 0.4 * fract(acak * 7.0), 0.3 + 0.4 * fract(acak * 13.0))));
		warna += vec3(0.8, 0.87, 1.0) * titik * step(0.86, acak) * bintang * min(1.0, d.y * 4.0);
	}
	ALBEDO = warna;
}
