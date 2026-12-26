extends Control

# Meteran analog klasik: jarum RPM, angka km/jam, gigi, serta pedal kopling dan gas

const Mesin = preload("res://mesin 4a-ge.gd")
const HURUF = preload("res://font/Xolonium-Regular.ttf")
const TINTA = Color("e610161d")
const KREM = Color("f4efe2")
const REDUP = Color("66f4efe2")
const ORANYE = Color("ff9f1c")
const MERAH = Color("ff4d4f")

const PUSAT = Vector2(122, 122)
const JARI = 118.0
const RPM_PENUH = 8.0
const SUDUT_AWAL = deg2rad(135)
const SAPUAN = deg2rad(270)

var mobil = null
var kmh = 0.0
var rpm = 0.0

var huruf_angka = _buat_huruf(20)
var huruf_laju = _buat_huruf(46)
var huruf_gigi = _buat_huruf(52)
var huruf_kecil = _buat_huruf(15)


func _buat_huruf(ukuran):
	var h = DynamicFont.new()
	h.font_data = HURUF
	h.size = ukuran
	h.use_filter = true
	return h


func _ready():
	# Muka meteran tidak pernah berubah, jadi cukup digambar sekali di lapisan belakang
	var muka = Control.new()
	muka.show_behind_parent = true
	muka.mouse_filter = MOUSE_FILTER_IGNORE
	muka.connect("draw", self, "_gambar_muka", [muka])
	add_child(muka)


func _process(delta):
	if mobil == null or not visible:
		return
	# Jarum dan angka dihaluskan sedikit supaya enak dibaca
	rpm = lerp(rpm, mobil.mesin.rpm, min(1.0, delta * 20.0))
	kmh = lerp(kmh, mobil.kmh(), min(1.0, delta * 12.0))
	update()


func _titik(nilai, jari):
	var s = SUDUT_AWAL + SAPUAN * nilai / RPM_PENUH
	return PUSAT + Vector2(cos(s), sin(s)) * jari


func _tulis(huruf, tengah, teks, warna, kanvas = self):
	var u = huruf.get_string_size(teks)
	kanvas.draw_string(huruf, Vector2(tengah.x - u.x / 2, tengah.y - u.y / 2 + huruf.get_ascent()).round(), teks, warna)


func _batang(y, nama, nilai, warna):
	draw_string(huruf_kecil, Vector2(8, y + 14), nama, KREM)
	draw_rect(Rect2(92, y + 2, 150, 12), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(92, y + 2, 150 * clamp(nilai, 0, 1), 12), warna)


func _gambar_muka(kanvas):
	var merah = Mesin.RPM_MERAH / 1000.0
	kanvas.draw_circle(PUSAT, JARI, TINTA)
	kanvas.draw_arc(PUSAT, JARI - 2, 0, TAU, 72, REDUP, 2.0, true)
	kanvas.draw_arc(PUSAT, JARI - 11, SUDUT_AWAL + SAPUAN * merah / RPM_PENUH, SUDUT_AWAL + SAPUAN, 12, MERAH, 9.0, true)
	for i in range(int(RPM_PENUH) * 2 + 1):
		var nilai = i / 2.0
		var utama = i % 2 == 0
		var warna = MERAH if nilai >= merah else KREM
		kanvas.draw_line(_titik(nilai, JARI - 7), _titik(nilai, JARI - (22 if utama else 15)), warna, 3.0 if utama else 1.5, true)
		if utama:
			_tulis(huruf_angka, _titik(nilai, JARI - 38), str(int(nilai)), warna, kanvas)


func _draw():
	if mobil == null:
		return
	var mesin = mobil.mesin

	if mesin.hidup:
		_tulis(huruf_kecil, PUSAT + Vector2(0, -36), "x1000 rpm", REDUP)
	else:
		_tulis(huruf_kecil, PUSAT + Vector2(0, -36), "MESIN MATI", MERAH)

	_tulis(huruf_laju, PUSAT + Vector2(0, 52), str(int(round(kmh))), KREM)
	_tulis(huruf_kecil, PUSAT + Vector2(0, 88), "km/h", KREM)

	var nilai_jarum = clamp(rpm / 1000.0, 0.0, RPM_PENUH + 0.15)
	var ujung = _titik(nilai_jarum, JARI - 16)
	var arah = (ujung - PUSAT).normalized()
	var sisi = arah.tangent() * 4.0
	draw_colored_polygon(PoolVector2Array([PUSAT - arah * 18 + sisi, ujung, PUSAT - arah * 18 - sisi]), ORANYE, PoolVector2Array(), null, null, true)
	draw_circle(PUSAT, 10, KREM)
	draw_circle(PUSAT, 6, Color("10161d"))

	# Gigi
	var kotak = Rect2(256, 84, 72, 76)
	draw_rect(kotak, TINTA)
	var injak = not mesin.otomatis and not mesin.kopling_otomatis
	draw_rect(kotak, ORANYE if mesin.kopling > 0.6 and injak else REDUP, false, 2.0)
	var nama_gigi = "R" if mesin.gigi < 0 else ("N" if mesin.gigi == 0 else str(mesin.gigi))
	_tulis(huruf_gigi, kotak.position + kotak.size / 2, nama_gigi, MERAH if mesin.gigi < 0 else KREM)
	_tulis(huruf_kecil, Vector2(292, 174), "GIGI", KREM)

	draw_rect(Rect2(0, 246, 250, 46) if injak else Rect2(0, 268, 250, 24), TINTA)
	if mesin.otomatis:
		_tulis(huruf_kecil, Vector2(292, 70), "AUTO", ORANYE)
	elif injak:
		_batang(250, "KOPLING", mesin.kopling, KREM)
	_batang(272, "GAS", mesin.gas, ORANYE)
