shader_type spatial;
render_mode unshaded;

// Satu bahan untuk semua lampu sewarna. Lampu mana yang menyala dipilih dari arah hadapnya:
// x = menghadap +X, y = menghadap -X, z = menghadap +Z, w = menghadap -Z

uniform vec4 albedo : hint_color = vec4(1.0);
uniform vec4 nyala = vec4(0.0);

varying float terang;

void vertex() {
	vec3 n = normalize((WORLD_MATRIX * vec4(NORMAL, 0.0)).xyz);
	terang = dot(vec4(step(0.7, n.x), step(0.7, -n.x), step(0.7, n.z), step(0.7, -n.z)), nyala);
}

void fragment() {
	ALBEDO = mix(albedo.rgb * 0.13, albedo.rgb + 0.08, terang);
}
