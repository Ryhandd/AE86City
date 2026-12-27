extends Node

# Pencahayaan kota. Bahan biasa diganti cahaya.shader saat game jalan supaya jauh lebih ringan
# (di editor bahannya tetap yang asli), lalu warna langitnya diatur sesuai jam.
# Malam hari shadernya ditambah lampu sorot AE86, dihitung per piksel.

const SHADER = preload("res://cahaya.shader")
const LANGIT = preload("res://langit.shader")
const SOROT = preload("res://sorot.shader")
const Jalur = preload("res://jalur.gd")

const JARI = 19.0 # lingkaran terang di bawah lampu jalan
const TROTOAR = 34.5 # tepi trotoar, dari garis tengah jalan
const LAMA_SEHARI = 1080.0 # detik untuk 24 jam kalau waktunya berjalan
const JAM_AWAL = 14.0
const JAM_TETAP = [-1.0, 12.0, 17.8, 22.0] # sesuai Pengaturan.waktu: berjalan, siang, sore, malam

const SIANG = {
	"atas": Vector3(0.631, 0.804, 0.906), "samping": Vector3(0.523, 0.659, 0.745), "bawah": Vector3(0.232, 0.357, 0.447),
	"zenit": Vector3(0.36, 0.63, 0.86), "cakrawala": Vector3(0.82, 0.92, 0.98), "tanah": Vector3(0.196, 0.337, 0.439),
	"matahari": Vector3(0, 0, 0), "bola": Vector3(1.0, 0.98, 0.9), "remang": 0.0, "gelap": 0.0, "energi": 1.0
}
const SORE = {
	"atas": Vector3(0.52, 0.47, 0.55), "samping": Vector3(0.43, 0.38, 0.45), "bawah": Vector3(0.25, 0.21, 0.27),
	"zenit": Vector3(0.22, 0.29, 0.52), "cakrawala": Vector3(0.98, 0.6, 0.33), "tanah": Vector3(0.3, 0.22, 0.25),
	"matahari": Vector3(0.75, 0.36, 0.13), "bola": Vector3(1.0, 0.72, 0.4), "remang": 0.12, "gelap": 0.45, "energi": 0.6
}
const MALAM = {
	"atas": Vector3(0.12, 0.16, 0.27), "samping": Vector3(0.09, 0.12, 0.21), "bawah": Vector3(0.05, 0.06, 0.11),
	"zenit": Vector3(0.012, 0.022, 0.06), "cakrawala": Vector3(0.07, 0.1, 0.2), "tanah": Vector3(0.02, 0.03, 0.06),
	"matahari": Vector3(0, 0, 0), "bola": Vector3(0.8, 0.86, 1.0), "remang": 0.42, "gelap": 1.0, "energi": 0.12
}
const URUTAN = [[0.0, MALAM], [5.0, MALAM], [6.4, SORE], [8.0, SIANG], [16.2, SIANG], [17.8, SORE], [19.4, MALAM], [24.0, MALAM]]

var jam = JAM_AWAL
var gelap = 0.0 # 0 = siang, 1 = malam
var ganti = {}
var bahan = [] # semua ShaderMaterial yang memakai cahaya.shader
var shader_malam = Shader.new()
var malam_dipakai = false
var sisa = 0.0
var langit = ShaderMaterial.new()
var lingkungan = null
var bahan_sorot = ShaderMaterial.new()
var genangan = Spatial.new() # cahaya lampu jalan di aspal dan trotoar
var sorot_npc = []

onready var ae86 = get_tree().get_nodes_in_group("mobil")[0]


func _ready():
	pause_mode = PAUSE_MODE_PROCESS # supaya mode foto bisa mengganti jam
	add_to_group("cahaya")
	shader_malam.code = SHADER.code \
		.replace("/*MALAM_ATAS*/", "uniform vec3 sorot_letak;\nuniform vec3 sorot_arah;\nuniform float sorot_kuat = 0.0;\nvarying vec3 dasar;\nvarying vec3 dari_sorot;") \
		.replace("/*MALAM_TITIK*/", "dasar = warna;\n\tdari_sorot = dunia - sorot_letak;") \
		.replace("/*MALAM_PIKSEL*/", "float jauh = length(dari_sorot);\n\tfloat kerucut = smoothstep(0.8, 0.985, dot(dari_sorot / jauh, sorot_arah));\n\tALBEDO += dasar * vec3(1.0, 0.92, 0.75) * (kerucut * sorot_kuat * min(1.0, 0.12 + jauh * 0.035) / (1.0 + jauh * jauh * 0.0009));")
	_telusuri(get_parent())
	_pasang_langit()
	bahan_sorot.shader = SOROT
	_pasang_genangan()
	_pasang_sorot_npc()
	Pengaturan.connect("berubah", self, "pakai_waktu")
	pakai_waktu()


# ---------------------------------------------------------------- bahan

func _telusuri(node):
	if node is MeshInstance and node.mesh:
		if node.material_override:
			_catat(node.material_override)
		else:
			for i in range(node.mesh.get_surface_count()):
				var asli = node.get_active_material(i)
				if asli is SpatialMaterial and _bisa(asli):
					if not ganti.has(asli):
						ganti[asli] = _buat(asli)
					node.set_surface_material(i, ganti[asli])
					_catat(ganti[asli])
				elif asli:
					_catat(asli)
	for anak in node.get_children():
		_telusuri(anak)


func _catat(m):
	if m is ShaderMaterial and m.shader == SHADER and not m in bahan:
		bahan.append(m)


func _bisa(m):
	return m.roughness >= 0.3 and m.metallic == 0.0 and not m.flags_transparent \
		and not m.flags_unshaded and m.albedo_texture == null


func _buat(m):
	var baru = ShaderMaterial.new()
	baru.shader = SHADER
	baru.set_shader_param("albedo", m.albedo_color)
	baru.set_shader_param("pakai_warna", 1.0 if m.vertex_color_use_as_albedo else 0.0)
	if m.emission_enabled:
		baru.set_shader_param("emisi", m.emission)
		baru.set_shader_param("kuat_emisi", m.emission_energy)
	return baru


# Untuk benda yang dibuat belakangan, misalnya sopir di dalam mobil
func tambahkan(node):
	var lama = bahan.size()
	_telusuri(node)
	if bahan.size() > lama:
		for i in range(lama, bahan.size()):
			bahan[i].shader = shader_malam if malam_dipakai else SHADER
		_terapkan()


# ---------------------------------------------------------------- langit dan jam

func _pasang_langit():
	langit.shader = LANGIT
	var kubah = MeshInstance.new()
	kubah.mesh = SphereMesh.new()
	kubah.mesh.radius = 1.0
	kubah.mesh.height = 2.0
	kubah.mesh.radial_segments = 24
	kubah.mesh.rings = 16
	kubah.material_override = langit
	kubah.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	kubah.extra_cull_margin = 16384.0
	add_child(kubah)
	var w = WorldEnvironment.new()
	lingkungan = preload("res://default_env.tres").duplicate()
	w.environment = lingkungan
	add_child(w)


func pakai_waktu():
	if Pengaturan.waktu > 0:
		jam = JAM_TETAP[Pengaturan.waktu]
	_terapkan()


func atur_jam(baru):
	jam = fposmod(baru, 24.0)
	_terapkan()


func _process(delta):
	if Pengaturan.waktu == 0 and not get_tree().paused:
		jam = fmod(jam + delta * 24.0 / LAMA_SEHARI, 24.0)
		sisa -= delta
		if sisa <= 0.0:
			sisa = 0.2
			_terapkan()
	if gelap > 0.0:
		_ikuti_sorot()


func _terapkan():
	var a = URUTAN[0]
	var b = URUTAN[1]
	for i in range(URUTAN.size() - 1):
		if jam >= URUTAN[i][0]:
			a = URUTAN[i]
			b = URUTAN[i + 1]
	var t = smoothstep(a[0], b[0], jam)
	var isi = {}
	for nama in SIANG:
		isi[nama] = lerp(a[1][nama], b[1][nama], t)
	gelap = isi.gelap
	# Matahari terbit di timur (+X), terbenam di barat. Malam hari yang tampak bulan.
	var sudut = (jam - 6.0) / 12.0 * PI
	if jam < 5.4 or jam > 18.6:
		sudut = fposmod(jam - 18.0, 24.0) / 12.0 * PI
	var arah = Vector3(cos(sudut), max(0.06, sin(sudut)), -0.35).normalized()

	if (gelap > 0.05) != malam_dipakai:
		malam_dipakai = gelap > 0.05
		for m in bahan:
			m.shader = shader_malam if malam_dipakai else SHADER
	for m in bahan:
		for nama in ["atas", "samping", "bawah", "remang", "matahari"]:
			m.set_shader_param(nama, isi[nama])
		m.set_shader_param("arah_matahari", arah)
	for nama in ["zenit", "cakrawala", "tanah", "bola"]:
		langit.set_shader_param(nama, isi[nama])
	langit.set_shader_param("arah_matahari", arah)
	langit.set_shader_param("bintang", clamp((gelap - 0.5) * 2.0, 0.0, 1.0))
	lingkungan.background_energy = isi.energi
	bahan_sorot.set_shader_param("kuat", clamp((gelap - 0.2) / 0.6, 0.0, 1.0))
	genangan.visible = gelap > 0.2
	_ikuti_sorot()


# ---------------------------------------------------------------- lampu

func _ikuti_sorot():
	var nyala = clamp((gelap - 0.2) / 0.7, 0.0, 1.0) * (1.0 if ae86.is_driving else 0.0)
	var b = ae86.global_transform
	var letak = b.xform(Vector3(0, 0.2, 3.6))
	var arah = (b.basis.z - b.basis.y * 0.06).normalized()
	if malam_dipakai:
		for m in bahan:
			m.set_shader_param("sorot_letak", letak)
			m.set_shader_param("sorot_arah", arah)
			m.set_shader_param("sorot_kuat", nyala * 3.4)
	for q in sorot_npc:
		var npc = q.get_parent()
		q.visible = gelap > 0.25 and (npc.keadaan == npc.JALAN or npc.keadaan == npc.MUNDUR)


# Lampu jalan: dua bidang terang per lampu, satu di aspal dan satu di trotoar yang lebih tinggi
func _pasang_genangan():
	var petak = {}
	for p in get_node("../kota").lampu_jalan:
		var garis_x = _terdekat(p.x, Jalur.GX)
		var garis_z = _terdekat(p.z, Jalur.GZ)
		var tegak = abs(p.x - garis_x) < abs(p.z - garis_z) # jalannya memanjang utara-selatan
		var geser = p.x - garis_x if tegak else p.z - garis_z
		var sisi = sign(geser)
		var kunci = Vector2(floor(p.x / 216.0), floor(p.z / 216.0))
		if not petak.has(kunci):
			petak[kunci] = SurfaceTool.new()
			petak[kunci].begin(Mesh.PRIMITIVE_TRIANGLES)
		for bagian in [[abs(geser) - JARI, TROTOAR, 0.63], [TROTOAR, abs(geser) + JARI, 1.54]]:
			for n in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
				var panjang = n[0] * JARI
				var lebar = bagian[n[1]]
				petak[kunci].add_uv(Vector2(n[0], (lebar - abs(geser)) / JARI))
				if tegak:
					petak[kunci].add_vertex(Vector3(garis_x + sisi * lebar, bagian[2], p.z + panjang))
				else:
					petak[kunci].add_vertex(Vector3(p.x + panjang, bagian[2], garis_z + sisi * lebar))
	for kunci in petak:
		var m = MeshInstance.new()
		m.mesh = petak[kunci].commit()
		m.material_override = bahan_sorot
		genangan.add_child(m)
	add_child(genangan)


func _terdekat(nilai, daftar):
	var hasil = daftar[0]
	for d in daftar:
		if abs(nilai - d) < abs(nilai - hasil):
			hasil = d
	return hasil


func _pasang_sorot_npc():
	var alat = SurfaceTool.new()
	alat.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
		alat.add_uv(Vector2(n[0], n[1]))
		alat.add_vertex(Vector3(n[0] * 5.5, -0.88, 16.0 + n[1] * 12.0))
	var bidang = alat.commit()
	for npc in get_node("../lalu lintas").mobil:
		var q = MeshInstance.new()
		q.mesh = bidang
		q.material_override = bahan_sorot
		npc.add_child(q)
		sorot_npc.append(q)
