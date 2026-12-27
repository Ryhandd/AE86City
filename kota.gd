extends Spatial

# Kota besar dari 4 "town 1" yang disambung. Di sini dibuat marka jalan, lampu merah di persimpangan
# baru, dan rona gedung tiap kota.

const Jalur = preload("res://jalur.gd")
const BAHAN = preload("res://kota.tres")
const RONA = [Vector3(1, 1, 1), Vector3(0.78, 1.0, 1.22), Vector3(1.22, 0.98, 0.78), Vector3(0.95, 1.12, 0.88)]
const PUTIH = Color(0.9, 0.88, 0.81)
const KUNING = Color(0.87, 0.49, 0.04)
# Gedung yang lebih jauh dari ini tidak digambar, sesuai Pengaturan.pandang. Dihilangkan per gedung
# utuh, bukan dipotong batas kamera, supaya tidak ada gedung yang tampak terbelah.
const PANDANG = [300.0, 560.0, 1500.0]
const BAGIAN_HIASAN = 0.6 # pohon dan lampu jalan lebih dulu hilang daripada gedung
const TINGGI_MARKA = 0.6

var bahan = [] # bahan utama tiap kota
var bahan_marka = BAHAN.duplicate()
var tiang = [] # MeshInstance lampu merah, berurutan sesuai nomor perempatan
var lampu_jalan = PoolVector3Array() # letak kepala lampu jalan di dunia
var petak_marka = {}
var potongan = [] # [node, AABB dunia, kali jarak]
var sisa = 0.0


func _ready():
	pause_mode = PAUSE_MODE_PROCESS # mode foto dan replay menjeda game
	var i = 0
	var tiang_asli = {}
	for kota in get_children():
		if not kota.has_meta("lampu"):
			continue
		var b = BAHAN.duplicate()
		b.set_shader_param("dinding", RONA[i % 4])
		bahan.append(b)
		i += 1
		for m in kota.get_children():
			if m is MeshInstance and m.name != "Kota_Marka":
				for n in range(m.mesh.get_surface_count()):
					if m.mesh.surface_get_material(n) == BAHAN:
						m.set_surface_material(n, b)
		kota.get_node("Kota_Marka").visible = false # diganti marka yang nyambung antar kota
		for p in kota.get_meta("lampu"):
			lampu_jalan.append(kota.global_transform.xform(p))
		var t = kota.get_node("Kota_Lampu_Merah")
		tiang_asli[Jalur.simpul_terdekat(_datar(kota.global_transform.xform(Vector3(0.21, 0, -1.37))))] = t
	for z in range(1, 4):
		for x in range(1, 4):
			var simpul = Vector2(x, z)
			tiang.append(tiang_asli[simpul] if tiang_asli.has(simpul) else _tiang_baru(tiang_asli.values()[0], simpul))
	_buat_marka()
	for kota in get_children():
		if kota is MeshInstance:
			_catat(kota, 1.0)
			continue
		for m in kota.get_children():
			if m is MeshInstance and m.visible and m.name != "Kota_Tanah":
				_catat(m, BAGIAN_HIASAN if m.name.begins_with("Hiasan") else 1.0)


func _catat(m, kali):
	potongan.append([m, m.global_transform.xform(m.get_aabb()), kali])


func _process(delta):
	sisa -= delta
	var kamera = get_viewport().get_camera()
	if sisa > 0.0 or kamera == null:
		return
	sisa = 0.15
	var p = kamera.global_transform.origin
	var batas = PANDANG[int(clamp(Pengaturan.pandang, 0, 2))]
	for b in potongan:
		var kotak = b[1]
		var x = max(max(kotak.position.x - p.x, p.x - kotak.end.x), 0.0)
		var z = max(max(kotak.position.z - p.z, p.z - kotak.end.z), 0.0)
		var j = batas * b[2]
		b[0].visible = x * x + z * z < j * j


func _datar(p):
	return Vector2(p.x, p.z)


func _tiang_baru(contoh, simpul):
	var t = contoh.duplicate()
	add_child(t)
	var p = Jalur.letak(simpul)
	t.global_transform = Transform(Basis(), Vector3(p.x - 0.21, contoh.global_transform.origin.y, p.y + 1.37))
	return t


# ---------------------------------------------------------------- marka

func _buat_marka():
	for i in range(1, 4):
		for j in range(4):
			_marka_besar(Vector2(i, j), Vector2(i, j + 1))
			_marka_besar(Vector2(j, i), Vector2(j + 1, i))
	for n in range(12):
		_marka_tepi(Jalur.TEPI[n], Jalur.TEPI[(n + 1) % 12])
	for i in range(1, 4):
		for j in range(1, 4):
			_marka_simpang(Vector2(i, j))
	for kunci in petak_marka:
		var m = MeshInstance.new()
		m.mesh = petak_marka[kunci].commit()
		m.material_override = bahan_marka
		add_child(m)
	petak_marka.clear()


# Persegi di jalan: "pusat" titik acuan, u arah jalan, dari/sampai sepanjang u, kiri/kanan menyamping
func _kotak(pusat, u, dari, sampai, kiri, kanan, warna):
	var v = Vector2(-u.y, u.x)
	var tengah = pusat + u * (dari + sampai) / 2.0
	var kunci = Vector2(floor(tengah.x / 216.0), floor(tengah.y / 216.0))
	if not petak_marka.has(kunci):
		petak_marka[kunci] = SurfaceTool.new()
		petak_marka[kunci].begin(Mesh.PRIMITIVE_TRIANGLES)
	var alat = petak_marka[kunci]
	var titik = [pusat + u * dari + v * kiri, pusat + u * sampai + v * kiri, pusat + u * sampai + v * kanan, pusat + u * dari + v * kanan]
	for n in [0, 1, 2, 0, 2, 3]:
		alat.add_normal(Vector3.UP)
		alat.add_color(warna)
		alat.add_vertex(Vector3(titik[n].x, TINGGI_MARKA, titik[n].y))


func _putus_putus(pusat, u, dari, sampai, geser, warna):
	var jumlah = int(round((sampai - dari - 13.0) / 25.7))
	var jeda = (sampai - dari - 13.0) / jumlah
	for n in range(jumlah + 1):
		_kotak(pusat, u, dari + n * jeda, dari + n * jeda + 13.0, geser - 0.45, geser + 0.45, warna)


func _marka_besar(dari, ke):
	var a = Jalur.letak(dari)
	var b = Jalur.letak(ke)
	var u = (b - a).normalized()
	var panjang = a.distance_to(b)
	var awal = 34.5 if Jalur.di_tepi(dari) else 53.4
	var akhir = panjang - (34.5 if Jalur.di_tepi(ke) else 53.4)
	for sisi in [-1.0, 1.0]:
		_kotak(a, u, awal, akhir, sisi * 28.65 - 0.35, sisi * 28.65 + 0.35, PUTIH)
		_putus_putus(a, u, awal + 17.0, akhir - 17.0, sisi * 17.25, PUTIH)
	# Jalan sambungan antar kota tidak punya taman tengah
	if (dari.x == 2 and ke.x == 2) or (dari.y == 2 and ke.y == 2):
		for sisi in [-0.9, 0.9]:
			_kotak(a, u, awal, akhir, sisi - 0.35, sisi + 0.35, KUNING)


func _marka_tepi(a, b):
	var garis = 17.0
	var p = Jalur.letak(a)
	var q = Jalur.letak(b)
	var pusat = (Jalur.letak(Vector2(0, 0)) + Jalur.letak(Vector2(4, 4))) / 2.0
	var sudut = [p, q]
	if p.x != q.x and p.y != q.y:
		sudut = [p, Vector2(p.x if a.x == 0 or a.x == 4 else q.x, p.y if a.y == 0 or a.y == 4 else q.y), q]
	for i in range(sudut.size() - 1):
		var u = (sudut[i + 1] - sudut[i]).normalized()
		var v = Vector2(-u.y, u.x)
		var ke_dalam = garis if v.dot(pusat - sudut[i]) > 0.0 else -garis
		var sela_awal = 53.0
		var sela_akhir = 53.0
		_putus_putus(sudut[i], u, sela_awal, sudut[i].distance_to(sudut[i + 1]) - sela_akhir, ke_dalam, KUNING)


func _marka_simpang(simpul):
	var p = Jalur.letak(simpul)
	for u in Jalur.ARAH:
		for sisi in [-1.0, 1.0]:
			for n in range(5):
				_kotak(p, u, 38.0, 48.0, sisi * (8.8 + n * 5.05) - 1.3, sisi * (8.8 + n * 5.05) + 1.3, PUTIH)
		# Garis berhenti, di lajur yang datang ke persimpangan
		_kotak(p, u, 50.2, 51.8, 5.0, 29.0, PUTIH)
