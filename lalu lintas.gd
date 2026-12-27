extends Node

# Mengatur mobil NPC: memunculkan, lampu merah, siapa yang boleh masuk persimpangan

const Jalur = preload("res://jalur.gd")
const MOBIL = preload("res://mobil npc.tscn")
const MODEL = [
	preload("res://car npc 1.glb"), preload("res://car npc 2.glb"), preload("res://car npc 3.glb"),
	preload("res://car npc 4.glb"), preload("res://car npc 5.glb")
]
const JUMLAH = 20
const JUMLAH_HP = 14
const PELUANG_PARKIR = 0.4
const LAMA_HIJAU = 9.0
const LAMA_KUNING = 2.2
const LAMA_KOSONG = 1.3 # semua merah sebentar

# AE86 dan pemain dilihat mobil NPC sebagai benda ini
class Benda:
	var tengah = Vector2()
	var arah = Vector2(0, 1)
	var kecepatan = Vector2()
	var jari = 2.55
	var bagian = [-3.3, 0.0, 3.3]
	var lama_diam = 0.0
	var sisa_pindah = 0.0
	var sabar = 2.0
	var minta_mundur = false
	func mengalah():
		return lama_diam > sabar

var jalur = Jalur.new()
var mobil = []
var benda = [] # semua yang bisa menghalangi jalan
var penabrak = [] # yang sedang bergerak bebas dan bisa menabrak
var waktu = 0.0
var giliran = 0
var sisa_giliran = LAMA_HIJAU
var bahan_roda = ShaderMaterial.new()
var lampu = {}
var letak_kamera = Vector2()
var ae86_benda = Benda.new()
var orang_benda = Benda.new()

onready var ae86 = get_tree().get_nodes_in_group("mobil")[0]
onready var orang = get_tree().get_nodes_in_group("player")[0]


func _ready():
	randomize()
	orang_benda.jari = 1.3
	orang_benda.bagian = [0.0]
	bahan_roda.shader = preload("res://cahaya.shader")
	bahan_roda.set_shader_param("albedo", Color.white)
	bahan_roda.set_shader_param("pakai_warna", 1.0)
	_pasang_lampu_merah()
	_segarkan_benda(0.0)
	for i in range(JUMLAH_HP if OS.has_feature("mobile") else JUMLAH):
		var m = MOBIL.instance()
		m.lalin = self
		m.siapkan(MODEL[i % MODEL.size()].instance(), i)
		add_child(m)
		mobil.append(m)
		_munculkan(m, 45.0, i % 3 == 0)
		benda.append(m)


func _exit_tree():
	jalur.bersihkan()


func _munculkan(m, jauh, parkir):
	var semua = jalur.lajur.values()
	for _coba in range(80):
		var l = semua[randi() % semua.size()]
		if parkir and not l.tempat_parkir.empty():
			var t = l.tempat_parkir[randi() % l.tempat_parkir.size()]
			if t[1] == null and kosong(l.di(t[0], -l.parkir), 14.0, m) and _jauh(l.di(t[0]), jauh):
				m.taruh(l, t[0], t)
				return
		elif not parkir:
			var s = rand_range(20.0, l.panjang - 90.0)
			if kosong(l.di(s), 32.0, m) and _jauh(l.di(s), jauh):
				m.taruh(l, s)
				return
	if parkir:
		_munculkan(m, jauh, false)
	elif jauh > 0.0:
		_munculkan(m, 0.0, false)


func pindahkan(m):
	_munculkan(m, 150.0, false)


func _jauh(p, jauh):
	return p.distance_to(ae86_benda.tengah) > jauh and p.distance_to(orang_benda.tengah) > jauh


func _physics_process(delta):
	waktu += delta
	_segarkan_benda(delta)
	sisa_giliran -= delta
	if sisa_giliran < -LAMA_KUNING - LAMA_KOSONG:
		giliran = (giliran + 1) % 4
		sisa_giliran = LAMA_HIJAU
	_nyalakan_lampu()


func _segarkan_benda(delta):
	var k = get_viewport().get_camera()
	if k:
		letak_kamera = Vector2(k.global_transform.origin.x, k.global_transform.origin.z)
	var b = ae86.global_transform
	ae86_benda.tengah = Vector2(b.origin.x, b.origin.z)
	ae86_benda.arah = Vector2(b.basis.z.x, b.basis.z.z).normalized()
	ae86_benda.kecepatan = Vector2(ae86.linear_velocity.x, ae86.linear_velocity.z) if ae86.mode == RigidBody.MODE_RIGID else Vector2.ZERO
	ae86_benda.lama_diam = ae86_benda.lama_diam + delta if ae86_benda.kecepatan.length() < 1.0 else 0.0
	ae86_benda.sabar = 8.0 if ae86.is_driving else 1.0 # mungkin cuma menunggu lampu merah
	var o = orang.global_transform.origin
	orang_benda.kecepatan = Vector2(orang.velocity.x, orang.velocity.z)
	orang_benda.lama_diam = orang_benda.lama_diam + delta if orang_benda.tengah.distance_to(Vector2(o.x, o.z)) < 0.02 else 0.0
	orang_benda.tengah = Vector2(o.x, o.z)

	benda = mobil.duplicate()
	benda.append(ae86_benda)
	if not ae86.is_driving:
		benda.append(orang_benda)
	penabrak = []
	if ae86_benda.kecepatan.length() > 2.0:
		penabrak.append(ae86_benda)
	for m in mobil:
		if m.keadaan == m.TERPENTAL and m.kecepatan.length() > 3.0:
			penabrak.append(m)


# ---------------------------------------------------------------- pertanyaan dari mobil NPC

func kosong(p, jari, kecuali):
	for o in benda:
		if o != kecuali and o.tengah.distance_squared_to(p) < jari * jari:
			return false
	return true


# Lajur l kosong dari "belakang" sampai "depan" di sekitar jarak s?
func lajur_kosong(l, s, belakang, depan, kecuali):
	var p = l.di(s)
	var arah = l.arah_di(s)
	for o in benda:
		if o == kecuali:
			continue
		var d = o.tengah - p
		if abs(arah.cross(d)) < 5.4 and d.dot(arah) > -belakang and d.dot(arah) < depan:
			return false
	return true


func lawan_kosong(m, jauh):
	for o in benda:
		var d = o.tengah - m.tengah
		if o != m and o.arah.dot(m.arah) < -0.5 and o.kecepatan.length() > 1.0 and d.dot(m.arah) > -5.0 and d.dot(m.arah) < jauh and abs(m.arah.cross(d)) < 18.0:
			return false
	return true


func boleh_lewat(k, m, sisa, tak_sempat_rem):
	if k.lampu >= 0:
		if k.lampu != giliran or sisa_giliran < -LAMA_KUNING:
			return false
		if sisa_giliran < 0.0 and not tak_sempat_rem:
			return false
	for lain in k.konflik:
		for p in lain.pemakai:
			if p != m:
				return false
		if lain.utama and not k.utama:
			# Beri jalan ke mobil yang lurus di jalan lingkar
			for o in mobil:
				if o.lajur == lain.dari and o.sambungan != null and o.keadaan == o.JALAN and o.laju > 3.0 and o.sambungan.konflik.has(k):
					var jauh = o.tengah.distance_to(lain.titik[0])
					if jauh / o.laju < 2.5:
						return false
	# Jangan masuk persimpangan kalau di seberangnya macet
	if sisa < 25.0:
		var ujung = k.ke.di(7.0)
		for o in benda:
			if o != m and o.tengah.distance_squared_to(ujung) < 80.0 and o.kecepatan.length() < 3.0:
				return false
	return true


func dekat_kamera(p, jauh):
	return letak_kamera.distance_squared_to(p) < jauh * jauh


# Dihitung tiap berapa langkah fisika
func jarang(p):
	return 1 if dekat_kamera(p, 90.0) else (2 if dekat_kamera(p, 200.0) else 4)


func tak_terlihat(p):
	var k = get_viewport().get_camera()
	if k == null:
		return true
	return not dekat_kamera(p, 300.0) or (k.is_position_behind(Vector3(p.x, 2.0, p.y)) and not dekat_kamera(p, 40.0))


# ---------------------------------------------------------------- lampu merah

func _pasang_lampu_merah():
	var tiang = get_node_or_null("../town 1/Kota_Lampu_Merah")
	if tiang == null:
		return
	for i in range(tiang.mesh.get_surface_count()):
		var asli = tiang.mesh.surface_get_material(i)
		if asli.resource_name in ["Lampu Merah", "Lampu Kuning", "Lampu Hijau"]:
			var b = ShaderMaterial.new()
			b.shader = preload("res://lampu merah.shader")
			b.set_shader_param("albedo", asli.albedo_color)
			tiang.set_surface_material(i, b)
			lampu[asli.resource_name] = [b, Plane()]


func _nyalakan_lampu():
	var merah = [1.0, 1.0, 1.0, 1.0]
	var kuning = [0.0, 0.0, 0.0, 0.0]
	var hijau = [0.0, 0.0, 0.0, 0.0]
	if sisa_giliran > 0.0:
		hijau[giliran] = 1.0
		merah[giliran] = 0.0
	elif sisa_giliran > -LAMA_KUNING:
		kuning[giliran] = 1.0
		merah[giliran] = 0.0
	var isi = {"Lampu Merah": merah, "Lampu Kuning": kuning, "Lampu Hijau": hijau}
	for nama in lampu:
		# Lampu yang menghadap +X dilihat mobil dari timur, -X dari barat, +Z dari selatan, -Z dari utara
		var a = isi[nama]
		var nyala = Plane(a[3], a[1], a[0], a[2])
		if nyala != lampu[nama][1]:
			lampu[nama][1] = nyala
			lampu[nama][0].set_shader_param("nyala", nyala)
