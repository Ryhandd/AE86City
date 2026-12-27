extends Control

# Kontrol sentuh untuk HP: tombolnya digambar sendiri supaya beberapa jari bisa ditekan bersamaan

const HURUF = preload("res://font/Xolonium-Regular.ttf")
const KREM = Color("f4efe2")
const ORANYE = Color("ff9f1c")
const TAHAN = {
	"kiri": "move_left", "kanan": "move_right", "gas": "move_forward", "rem": "move_backward",
	"kopling": "kopling", "tangan": "rem_tangan", "lari": "run", "lompat": "jump"
}
const SEKALI = {
	"masuk": "interact", "keluar": "interact", "naik": "gigi_naik", "turun": "gigi_turun",
	"starter": "starter", "kamera": "ganti_kamera", "reset": "reset_mobil", "jeda": "ui_cancel",
	"mulai": "mulai_acara", "replay": "replay"
}
const JARI_STIK = 90.0

var mobil = null
var acara = null
var studio = null
var tombol = {} # nama: [posisi, jari-jari, tulisan]
var jari = {} # nomor jari: nama tombol, "stik", atau "lihat"
var stik_pusat = Vector2()
var stik = Vector2()
var huruf = DynamicFont.new()
var gambar_terakhir = 0


func _ready():
	huruf.font_data = HURUF
	huruf.size = 20
	huruf.use_filter = true


func _notification(apa):
	if apa == NOTIFICATION_PAUSED or apa == NOTIFICATION_VISIBILITY_CHANGED:
		lepas_semua()


func _process(_delta):
	if visible and mobil:
		_susun()
		# Gambar ulang hanya kalau ada yang berubah
		var kunci = [tombol.keys(), jari.values(), stik, stik_pusat, rect_size].hash()
		if kunci != gambar_terakhir:
			gambar_terakhir = kunci
			update()


# Tepi layar yang aman dari poni kamera, dalam satuan tampilan game
func area_aman():
	var layar = rect_size
	var jendela = OS.window_size
	var aman = OS.get_window_safe_area()
	if jendela.x <= 0 or aman.size.x <= 0 or not OS.has_feature("mobile"):
		return Rect2(Vector2.ZERO, layar)
	var kali = layar.x / jendela.x
	return Rect2(aman.position * kali, aman.size * kali).clip(Rect2(Vector2.ZERO, layar))


func _susun():
	var a = area_aman()
	var kiri = a.position.x
	var kanan = a.end.x
	var bawah = a.end.y
	var atas = a.position.y
	var lama = tombol.keys()
	tombol = {"jeda": [Vector2(kanan - 52, atas + 52), 36, "II"]}
	if mobil.is_driving:
		tombol["kiri"] = [Vector2(kiri + 100, bawah - 100), 72, "<"]
		tombol["kanan"] = [Vector2(kiri + 262, bawah - 100), 72, ">"]
		tombol["gas"] = [Vector2(kanan - 100, bawah - 110), 80, "GAS"]
		tombol["rem"] = [Vector2(kanan - 268, bawah - 92), 66, "REM"]
		tombol["tangan"] = [Vector2(kanan - 400, bawah - 64), 46, "REM\nTANGAN"]
		tombol["kamera"] = [Vector2(kanan - 140, atas + 52), 36, "KAM"]
		tombol["reset"] = [Vector2(kanan - 228, atas + 52), 36, "BALIK"]
		tombol["keluar"] = [Vector2(kanan - 316, atas + 52), 36, "TURUN"]
		if not mobil.mesin.otomatis:
			tombol["naik"] = [Vector2(kanan - 76, bawah - 270), 52, "+"]
			tombol["turun"] = [Vector2(kanan - 200, bawah - 250), 52, "-"]
			if not mobil.mesin.kopling_otomatis:
				tombol["kopling"] = [Vector2(kiri + 100, bawah - 268), 72, "KOPLING"]
				if not mobil.mesin.hidup:
					tombol["starter"] = [Vector2(kiri + 262, bawah - 268), 60, "START"]
	else:
		tombol["kamera"] = [Vector2(kanan - 140, atas + 52), 36, "KAM"]
		tombol["lompat"] = [Vector2(kanan - 100, bawah - 110), 66, "LOMPAT"]
		tombol["lari"] = [Vector2(kanan - 250, bawah - 90), 58, "LARI"]
		if mobil.player_near:
			tombol["masuk"] = [Vector2(kanan - 120, bawah - 270), 66, "MASUK"]
	if acara.tawaran >= 0:
		tombol["mulai"] = [Vector2(kiri + a.size.x / 2.0, bawah - 90), 62, "MULAI"]
	elif mobil.is_driving and studio.tawaran > 0.0:
		tombol["replay"] = [Vector2(kiri + a.size.x / 2.0, bawah - 80), 52, "REPLAY"]
	# Lepaskan tombol yang barusan hilang, misalnya saat turun dari mobil
	for nama in lama:
		if not tombol.has(nama):
			for i in jari.keys():
				if jari[i] == nama:
					_lepas(i)
	if mobil.is_driving:
		for i in jari.keys():
			if jari[i] == "stik":
				_lepas(i)


func _tombol_di(titik):
	var hasil = ""
	var terdekat = 1.25
	for nama in tombol:
		var jarak = titik.distance_to(tombol[nama][0]) / tombol[nama][1]
		if jarak < terdekat:
			terdekat = jarak
			hasil = nama
	return hasil


func _input(event):
	if not is_visible_in_tree() or mobil == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_tekan(event.index, event.position)
		else:
			_lepas(event.index)
	elif event is InputEventScreenDrag and jari.has(event.index):
		var nama = jari[event.index]
		if nama == "lihat":
			get_tree().call_group("kamera", "putar_kamera", event.relative)
		elif nama == "stik":
			_geser_stik(event.position)
		elif nama == "kiri" or nama == "kanan":
			# Jempol boleh digeser antara tombol kiri dan kanan
			var baru = _tombol_di(event.position)
			if baru != nama and (baru == "kiri" or baru == "kanan"):
				_lepas(event.index)
				_tekan(event.index, event.position)


func _tekan(i, titik):
	var nama = _tombol_di(titik)
	if nama == "":
		if not mobil.is_driving and titik.x < rect_size.x * 0.4 and not "stik" in jari.values():
			nama = "stik"
			stik_pusat = titik
		else:
			nama = "lihat"
	jari[i] = nama
	if TAHAN.has(nama):
		Input.action_press(TAHAN[nama])
	elif SEKALI.has(nama):
		_kirim(SEKALI[nama], true)


func _lepas(i):
	if not jari.has(i):
		return
	var nama = jari[i]
	jari.erase(i)
	if nama == "stik":
		stik = Vector2.ZERO
		for aksi in ["move_left", "move_right", "move_forward", "move_backward"]:
			Input.action_release(aksi)
	elif TAHAN.has(nama) and not nama in jari.values():
		Input.action_release(TAHAN[nama])
	elif SEKALI.has(nama):
		_kirim(SEKALI[nama], false)


func lepas_semua():
	for i in jari.keys():
		_lepas(i)


func _kirim(aksi, ditekan):
	var ev = InputEventAction.new()
	ev.action = aksi
	ev.pressed = ditekan
	Input.parse_input_event(ev)


func _geser_stik(titik):
	stik = ((titik - stik_pusat) / JARI_STIK).limit_length(1.0)
	_tuas("move_left", -stik.x)
	_tuas("move_right", stik.x)
	_tuas("move_forward", -stik.y)
	_tuas("move_backward", stik.y)


func _tuas(aksi, kuat):
	if kuat > 0.15:
		Input.action_press(aksi, kuat)
	else:
		Input.action_release(aksi)


func _draw():
	var ditekan = jari.values()
	for nama in tombol:
		var t = tombol[nama]
		var aktif = nama in ditekan
		draw_circle(t[0], t[1], Color(ORANYE.r, ORANYE.g, ORANYE.b, 0.75) if aktif else Color(0.06, 0.09, 0.11, 0.55))
		draw_arc(t[0], t[1], 0, TAU, 40, Color(KREM.r, KREM.g, KREM.b, 0.55), 2.0, true)
		_gambar_isi(nama, t, Color("10161d") if aktif else KREM)
	if not mobil.is_driving:
		var pusat = stik_pusat if "stik" in ditekan else Vector2(area_aman().position.x + 150, rect_size.y - 150)
		draw_circle(pusat, JARI_STIK, Color(0.06, 0.09, 0.11, 0.4))
		draw_arc(pusat, JARI_STIK, 0, TAU, 48, Color(KREM.r, KREM.g, KREM.b, 0.45), 2.0, true)
		draw_circle(pusat + stik * JARI_STIK * 0.6, 38, Color(KREM.r, KREM.g, KREM.b, 0.7))


func _gambar_isi(nama, t, warna):
	var p = t[0]
	var r = t[1] * 0.42
	match nama:
		"kiri":
			_segitiga(p, Vector2(-r, 0), warna)
		"kanan":
			_segitiga(p, Vector2(r, 0), warna)
		"naik":
			_segitiga(p, Vector2(0, -r), warna)
		"turun":
			_segitiga(p, Vector2(0, r), warna)
		"jeda":
			draw_rect(Rect2(p.x - 11, p.y - 13, 7, 26), warna)
			draw_rect(Rect2(p.x + 4, p.y - 13, 7, 26), warna)
		_:
			var baris = t[2].split("\n")
			var kali = min(1.0, t[1] * 1.7 / max(1.0, _terlebar(baris)))
			var tinggi = huruf.get_height()
			draw_set_transform(p, 0, Vector2(kali, kali))
			for i in range(baris.size()):
				var x = -huruf.get_string_size(baris[i]).x / 2
				draw_string(huruf, Vector2(x, (i - baris.size() / 2.0) * tinggi + huruf.get_ascent()), baris[i], warna)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _terlebar(baris):
	var hasil = 0.0
	for b in baris:
		hasil = max(hasil, huruf.get_string_size(b).x)
	return hasil


func _segitiga(p, arah, warna):
	var sisi = arah.tangent()
	draw_colored_polygon(PoolVector2Array([p + arah, p - arah * 0.7 + sisi, p - arah * 0.7 - sisi]), warna)
