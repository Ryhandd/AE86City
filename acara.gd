extends Spatial

# Balapan waktu dan antar tahu. Dimulai dari lingkaran di jalan atau dari menu.

const Jalur = preload("res://jalur.gd")
const SKALA = 2.66
const TINGGI = 1.527 # titik tengah mobil saat ban di aspal
const JARI_GERBANG = 30.0
const LANGKAH_HANTU = 0.1 # detik antar titik rekaman mobil bayangan
const DI_SIMPANG = 42.0
const PUTAR_BALIK = 1300.0 # unit; lebih baik memutar satu blok daripada ini
const ORANYE = Color("ff9f1c")
const PUTIH_TAHU = Color("fff3d6")

# Rute = persimpangan yang dilewati, Vector2(garis barat-timur, garis utara-selatan), lihat jalur.gd
const BALAPAN = [
	{"id": "pusat", "nama": "Putaran Pusat", "rute": [Vector2(1, 3), Vector2(1, 2), Vector2(2, 2), Vector2(3, 2), Vector2(3, 3), Vector2(2, 3)]},
	{"id": "delapan", "nama": "Angka Delapan", "rute": [Vector2(2, 2), Vector2(2, 1), Vector2(3, 1), Vector2(3, 2), Vector2(2, 2), Vector2(2, 3), Vector2(1, 3), Vector2(1, 2)]},
	{"id": "besar", "nama": "Keliling Kota", "rute": [Vector2(2, 4), Vector2(3, 4), Vector2(4, 4), Vector2(4, 3), Vector2(4, 2), Vector2(4, 1), Vector2(4, 0), Vector2(3, 0), Vector2(2, 0), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(0, 2), Vector2(0, 3), Vector2(0, 4), Vector2(1, 4)]},
]
const TAHU = 3 # nomor acara antar tahu, sesudah tiga balapan
const LAJUR_TOKO = "1,4 > 1,3 luar"

enum {SANTAI, HITUNG, BALAP, ANTAR}

var keadaan = SANTAI
var tawaran = -1 # nomor acara yang bisa dimulai di sini, -1 = tidak ada
var acara = -1
var waktu = 0.0
var hitung = 0.0
var gerbang = [] # titik yang harus dilewati, berurutan
var ke = 0
var rute_peta = [] # garis di peta kecil
var tujuan = null # Vector2, untuk peta
var awal = [] # Transform mulai tiap acara
var hasil = "" # tulisan sesudah selesai
var sisa_hasil = 0.0

var rekaman = PoolRealArray()
var hantu_data = PoolRealArray()
var pecahan = []
var pecahan_lalu = []

var tahu = 100.0
var batas_waktu = 0.0
var alamat = null # tempat parkir tujuan
var arah_alamat = Vector2() # arah jalan di depannya
var antaran = 0 # berhasil berturut-turut
var kecepatan_lalu = Vector3()
var guncang = 0.0
var sisa_rute = 0.0

var penanda = []
var tanda_gerbang = null
var tanda_berikut = null
var hantu = Spatial.new()
var bahan_hantu = SpatialMaterial.new()

onready var ae86 = get_tree().get_nodes_in_group("mobil")[0]
onready var orang = get_tree().get_nodes_in_group("player")[0]
onready var lalin = get_node("../lalu lintas")


func _ready():
	for b in BALAPAN:
		awal.append(_letak_mulai(b.rute))
	_buka_toko()
	for i in range(4):
		var p = _buat_tanda(PUTIH_TAHU if i == TAHU else ORANYE, 7.0, 5.0)
		p.translation = Vector3(awal[i].origin.x, 0.6, awal[i].origin.z)
		penanda.append(p)
	tanda_gerbang = _buat_tanda(ORANYE, 26.0, 13.0)
	tanda_berikut = _buat_tanda(Color(1, 1, 1, 0.45), 26.0, 5.0)
	_buat_hantu()
	ae86.connect("nabrak", self, "_nabrak")
	_beres()


func nama_acara(i):
	return "Antar Tahu" if i == TAHU else BALAPAN[i].nama


func rekor_acara(i):
	if i == TAHU:
		var n = Rekor.ambil("tahu_beruntun", 0)
		return "rekor %d antaran beruntun" % n if n > 0 else "belum pernah"
	var t = Rekor.ambil("waktu_" + BALAPAN[i].id, 0.0)
	return "rekor " + Rekor.waktu(t) if t > 0.0 else "belum ada rekor"


# ---------------------------------------------------------------- persiapan

func _letak_mulai(rute):
	var a = Jalur.tengah_jalan(rute[0])
	var u = (Jalur.tengah_jalan(rute[1]) - a).normalized()
	var geser = 6.5 if Jalur.di_tepi(rute[0]) and Jalur.di_tepi(rute[1]) else 17.25
	return _hadapkan(a + u * 75.0 + Vector2(u.y, -u.x) * geser, u)


func _hadapkan(p, u):
	return Transform(Basis(Vector3.UP, atan2(u.x, u.y)), Vector3(p.x, TINGGI, p.y))


# Tempat parkir di depan toko dipesan supaya tidak dipakai mobil NPC
func _buka_toko():
	var l = lalin.jalur.lajur[LAJUR_TOKO]
	var t = l.tempat_parkir[int(l.tempat_parkir.size() / 2)]
	for m in lalin.mobil:
		if m.tempat == t:
			lalin._munculkan(m, 100.0, false)
	t[1] = self
	awal.append(_hadapkan(l.di(t[0], -l.parkir), l.arah_di(t[0])))


func _buat_tanda(warna, jari, tinggi):
	var alat = SurfaceTool.new()
	alat.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bening = Color(warna.r, warna.g, warna.b, 0.0)
	var pekat = Color(warna.r, warna.g, warna.b, warna.a * 0.75)
	for i in range(32):
		var a = Vector3(sin(i * TAU / 32), 0, cos(i * TAU / 32)) * jari
		var b = Vector3(sin((i + 1) * TAU / 32), 0, cos((i + 1) * TAU / 32)) * jari
		var atas = Vector3.UP * tinggi
		for t in [[a, pekat], [b, pekat], [b + atas, bening], [a, pekat], [b + atas, bening], [a + atas, bening]]:
			alat.add_color(t[1])
			alat.add_vertex(t[0])
	var bahan = SpatialMaterial.new()
	bahan.flags_unshaded = true
	bahan.flags_transparent = true
	bahan.vertex_color_use_as_albedo = true
	bahan.params_cull_mode = SpatialMaterial.CULL_DISABLED
	var m = MeshInstance.new()
	m.mesh = alat.commit()
	m.material_override = bahan
	add_child(m)
	return m


func _buat_hantu():
	var bahan = bahan_hantu
	bahan.flags_unshaded = true
	bahan.flags_transparent = true
	bahan.params_depth_draw_mode = SpatialMaterial.DEPTH_DRAW_ALWAYS
	bahan.albedo_color = Color(0.45, 0.85, 1.0, 0.4)
	var asal = ae86.global_transform.affine_inverse()
	for jalan in ["toyota ae86/body", "VehicleWheel/roda_fl", "VehicleWheel2/roda_fr", "VehicleWheel3/roda_br", "VehicleWheel4/roda_bl"]:
		var contoh = ae86.get_node(jalan)
		var m = MeshInstance.new()
		m.mesh = contoh.mesh
		m.material_override = bahan
		m.transform = asal * contoh.global_transform
		hantu.add_child(m)
	add_child(hantu)


# ---------------------------------------------------------------- mulai dan berhenti

func mulai(i):
	_beres()
	if not ae86.is_driving:
		ae86.masuk_mobil(orang)
	acara = i
	hasil = ""
	_taruh_mobil(awal[i])
	if i == TAHU:
		_mulai_antar()
	else:
		_mulai_balap()


func _taruh_mobil(t):
	ae86.mode = RigidBody.MODE_RIGID
	ae86._ke_posisi(t)
	ae86.steering = 0.0
	ae86.mesin.gigi = 1 if ae86.mesin.otomatis or ae86.mesin.kopling_otomatis else 0
	ae86._pakai_kamera(ae86.kamera_luar.current)
	# Kosongkan jalan di sekitar garis mulai
	lalin._segarkan_benda(0.0)
	var p = Vector2(t.origin.x, t.origin.z)
	for m in lalin.mobil:
		if m.tengah.distance_to(p) < 75.0:
			lalin._munculkan(m, 200.0, false)


func _mulai_balap():
	var b = BALAPAN[acara]
	gerbang.clear()
	for n in range(1, b.rute.size() + 1):
		gerbang.append(Jalur.tengah_jalan(b.rute[n % b.rute.size()]))
	var garis = Vector2(awal[acara].origin.x, awal[acara].origin.z)
	gerbang.append(garis)
	rute_peta = [garis] + gerbang
	ke = 0
	waktu = 0.0
	hitung = 3.0
	rekaman = PoolRealArray()
	pecahan = []
	hantu_data = Rekor.ambil("hantu_" + b.id, PoolRealArray())
	pecahan_lalu = Rekor.ambil("pecahan_" + b.id, [])
	keadaan = HITUNG
	ae86.terkunci = true
	_pasang_gerbang()


func batalkan():
	if keadaan != SANTAI:
		antaran = 0
		_selesai("%s dibatalkan" % nama_acara(acara))


func _selesai(teks):
	hasil = teks
	sisa_hasil = 9.0
	_beres()


func _beres():
	if alamat != null:
		alamat[1] = null
		alamat = null
	keadaan = SANTAI
	ae86.terkunci = false
	gerbang = []
	rute_peta = []
	tujuan = null
	tanda_gerbang.visible = false
	tanda_berikut.visible = false
	hantu.visible = false


func _pasang_gerbang():
	tanda_gerbang.visible = ke < gerbang.size()
	tanda_berikut.visible = ke + 1 < gerbang.size()
	if tanda_gerbang.visible:
		tujuan = gerbang[ke]
		tanda_gerbang.translation = Vector3(tujuan.x, 0.5, tujuan.y)
	if tanda_berikut.visible:
		tanda_berikut.translation = Vector3(gerbang[ke + 1].x, 0.5, gerbang[ke + 1].y)


# ---------------------------------------------------------------- jalan

func _unhandled_input(event):
	if event.is_action_pressed("mulai_acara") and tawaran >= 0:
		mulai(tawaran)


func _physics_process(delta):
	sisa_hasil -= delta
	var p = Vector2(ae86.global_transform.origin.x, ae86.global_transform.origin.z)
	if keadaan != SANTAI and not ae86.is_driving:
		batalkan()
	tawaran = -1
	for i in range(penanda.size()):
		penanda[i].visible = keadaan == SANTAI
		if keadaan == SANTAI and ae86.is_driving and p.distance_to(Vector2(awal[i].origin.x, awal[i].origin.z)) < 13.0:
			tawaran = i
	if keadaan == SANTAI and acara == TAHU and sisa_hasil > 0.0 and antaran > 0 and ae86.is_driving:
		tawaran = TAHU
	match keadaan:
		HITUNG:
			hitung -= delta
			if hitung <= 0.0:
				keadaan = BALAP
				ae86.terkunci = false
		BALAP:
			_balap(delta, p)
		ANTAR:
			_antar(delta, p)


func _balap(delta, p):
	waktu += delta
	if waktu >= rekaman.size() / 3 * LANGKAH_HANTU:
		rekaman.append(p.x)
		rekaman.append(p.y)
		rekaman.append(ae86._hadap())
	_gerakkan_hantu()
	if p.distance_to(gerbang[ke]) > (14.0 if ke == gerbang.size() - 1 else JARI_GERBANG):
		return
	pecahan.append(waktu)
	if pecahan_lalu.size() == gerbang.size() and ke < gerbang.size() - 1:
		var beda = waktu - pecahan_lalu[ke]
		ae86.emit_signal("pesan", ("+%.2f" if beda >= 0.0 else "%.2f") % beda)
	ke += 1
	_pasang_gerbang()
	if ke == gerbang.size():
		_finis()


func _finis():
	var b = BALAPAN[acara]
	var lama = Rekor.ambil("waktu_" + b.id, 0.0)
	var teks = "%s selesai  %s" % [b.nama, Rekor.waktu(waktu)]
	if lama <= 0.0 or waktu < lama:
		Rekor.simpan("waktu_" + b.id, waktu)
		Rekor.simpan("hantu_" + b.id, rekaman)
		Rekor.simpan("pecahan_" + b.id, pecahan)
		teks += "\nRekor baru!" if lama > 0.0 else "\nRekor pertama tersimpan"
	else:
		teks += "\nRekor %s  (+%.2f)" % [Rekor.waktu(lama), waktu - lama]
	_selesai(teks)


func _gerakkan_hantu():
	var n = int(waktu / LANGKAH_HANTU)
	hantu.visible = (n + 1) * 3 + 2 < hantu_data.size()
	if hantu.visible:
		var t = waktu / LANGKAH_HANTU - n
		var i = n * 3
		var x = lerp(hantu_data[i], hantu_data[i + 3], t)
		var z = lerp(hantu_data[i + 1], hantu_data[i + 4], t)
		hantu.transform = Transform(Basis(Vector3.UP, lerp_angle(hantu_data[i + 2], hantu_data[i + 5], t)), Vector3(x, TINGGI, z))
		# Memudar kalau berimpit, supaya mobil sendiri tidak tertutup
		var dekat = hantu.translation.distance_to(ae86.translation)
		bahan_hantu.albedo_color.a = 0.45 * clamp((dekat - 4.0) / 10.0, 0.0, 1.0)


# ---------------------------------------------------------------- antar tahu

func _mulai_antar():
	var dari = Vector2(awal[TAHU].origin.x, awal[TAHU].origin.z)
	var pilihan = []
	for l in lalin.jalur.lajur.values():
		for t in l.tempat_parkir:
			var d = l.di(t[0], -l.parkir).distance_to(dari)
			if t[1] == null and d > 550.0 and d < 1500.0:
				pilihan.append([l, t])
	var pilih = pilihan[randi() % pilihan.size()]
	alamat = pilih[1]
	alamat[1] = self
	tujuan = pilih[0].di(alamat[0], -pilih[0].parkir)
	arah_alamat = pilih[0].arah_di(alamat[0])
	rute_peta = cari_rute(dari, tujuan)
	var panjang = 0.0
	for i in range(rute_peta.size() - 1):
		panjang += rute_peta[i].distance_to(rute_peta[i + 1])
	# Rata-rata 43 km/jam ditambah waktu belok, makin beruntun makin ketat
	batas_waktu = (panjang / 32.0 + rute_peta.size() * 2.5 + 12.0) * max(0.75, 1.0 - antaran * 0.04)
	waktu = 0.0
	tahu = 100.0
	guncang = 0.0
	kecepatan_lalu = Vector3()
	tanda_gerbang.visible = true
	tanda_gerbang.translation = Vector3(tujuan.x, 0.6, tujuan.y)
	keadaan = ANTAR
	ae86.emit_signal("pesan", "Antar tahunya, jangan sampai hancur!")


func _antar(delta, p):
	waktu += delta
	# Tahu rusak kalau diguncang: rem mendadak, belok kasar, atau drift yang menyentak
	var a = (ae86.linear_velocity - kecepatan_lalu) / delta / SKALA
	kecepatan_lalu = ae86.linear_velocity
	a.y = 0.0
	guncang = lerp(guncang, min(a.length(), 40.0), 0.12)
	tahu -= max(0.0, guncang - 8.5) * 1.1 * delta
	sisa_rute -= delta
	if sisa_rute <= 0.0:
		sisa_rute = 0.5
		rute_peta = cari_rute(p, tujuan)
	if tahu <= 0.0:
		antaran = 0
		_selesai("Gagal, tahunya hancur")
	elif waktu >= batas_waktu:
		antaran = 0
		_selesai("Gagal, kelamaan. Pelanggannya keburu tidur")
	elif p.distance_to(tujuan) < 20.0 and ae86.linear_velocity.length() / SKALA < 1.5:
		antaran += 1
		Rekor.simpan("tahu_antaran", Rekor.ambil("tahu_antaran", 0) + 1)
		if antaran > Rekor.ambil("tahu_beruntun", 0):
			Rekor.simpan("tahu_beruntun", antaran)
		var nilai = "sempurna" if tahu > 90.0 else ("bagus" if tahu > 65.0 else "agak penyok")
		_selesai("Tahu sampai, %s (%d%%)  sisa %d detik\n%d antaran beruntun" % [nilai, ceil(tahu), batas_waktu - waktu, antaran])


func _nabrak(kuat):
	if keadaan == ANTAR:
		tahu -= kuat * 4.0
		ae86.emit_signal("pesan", "Tahunya kebentur!")


# Rute lewat jalan dari p ke q: [Vector2, ...]. Sebisa mungkin tidak menyuruh putar balik,
# dan sampai di sisi jalan yang benar.
func cari_rute(p, q):
	var a = _ruas(p)
	var b = _ruas(q)
	var hadap = ae86._hadap()
	hadap = Vector2(sin(hadap), cos(hadap))
	if a == b and (q - p).dot(arah_alamat) > 0.0:
		return [p, q]
	var terbaik = []
	var terpendek = INF
	for awal_ruas in a:
		for akhir_ruas in b:
			for x_dulu in [true, false]:
				var titik = [p, Jalur.tengah_jalan(awal_ruas)]
				var s = awal_ruas
				while s != akhir_ruas:
					if (s.x != akhir_ruas.x) if x_dulu else (s.y == akhir_ruas.y):
						s.x += sign(akhir_ruas.x - s.x)
					else:
						s.y += sign(akhir_ruas.y - s.y)
					titik.append(Jalur.tengah_jalan(s))
				titik.append(q)
				if titik.size() > 2 and titik[1].distance_to(p) < DI_SIMPANG:
					titik.remove(1) # sudah di persimpangannya
				var panjang = 0.0
				if (titik[1] - p).normalized().dot(hadap) < -0.3:
					panjang += PUTAR_BALIK
				if (q - titik[-2]).dot(arah_alamat) < 0.0:
					panjang += PUTAR_BALIK
				for i in range(titik.size() - 1):
					panjang += titik[i].distance_to(titik[i + 1])
				if panjang < terpendek:
					terpendek = panjang
					terbaik = titik
	return terbaik


# Dua persimpangan yang mengapit p
func _ruas(p):
	var dekat = Jalur.simpul_terdekat(p)
	var c = Jalur.letak(dekat)
	if p.distance_to(Jalur.tengah_jalan(dekat)) < DI_SIMPANG:
		return [dekat, dekat]
	var lain = dekat
	if abs(p.x - c.x) > abs(p.y - c.y):
		lain.x = clamp(lain.x + sign(p.x - c.x), 0, 4)
	else:
		lain.y = clamp(lain.y + sign(p.y - c.y), 0, 4)
	return [dekat, lain] if dekat.x + dekat.y < lain.x + lain.y else [lain, dekat]


# ---------------------------------------------------------------- tulisan untuk HUD

func tulisan():
	match keadaan:
		HITUNG:
			return "%s\nSiap-siap" % nama_acara(acara)
		BALAP:
			return "%s\nGerbang %d dari %d" % [Rekor.waktu(waktu), min(ke + 1, gerbang.size()), gerbang.size()]
		ANTAR:
			return "Antar tahu  sisa %s\nTahu %d%%" % [Rekor.waktu(max(0.0, batas_waktu - waktu)), ceil(tahu)]
	if sisa_hasil > 0.0:
		return hasil + ("\n" + _cara_mulai("Antar lagi") if tawaran == TAHU else "")
	if tawaran >= 0:
		return "%s, %s\n%s" % [nama_acara(tawaran), rekor_acara(tawaran), _cara_mulai("mulai")]
	return ""


func _cara_mulai(apa):
	if Pengaturan.sentuh:
		return "Ketuk MULAI"
	return "Enter untuk " + apa.to_lower()


# Angka besar di tengah layar saat hitungan mundur
func aba_aba():
	if keadaan == HITUNG:
		return str(int(ceil(hitung)))
	return "GAS!" if keadaan == BALAP and waktu < 0.8 else ""
