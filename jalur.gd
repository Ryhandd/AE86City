extends Reference

# Peta jalan untuk mobil NPC: 24 lajur dan sambungannya di 5 persimpangan. Lalu lintasnya di kiri.
# Semua titik memakai Vector2(x, z) dunia. "Kiri" dan "kanan" dilihat dari arah jalan mobil.

const TENGAH = Vector2(0.21, -1.37)
const JARAK_TITIK = 6.0
const BATAS_LENGAN = 30.0 # satuan per detik, sekitar 40 km/jam
const BATAS_LINGKAR = 36.0 # sekitar 49 km/jam
const PARKIR_PINGGIR = 7.8 # dari tengah lajur ke tempat parkir di sebelah kirinya
const PARKIR_LUAR = 5.9 # lajur terluar mepet pagar kota
const JARAK_PARKIR = 30.0
const LEBAR_KONFLIK = 5.8

class Lajur:
	var nama = ""
	var titik = []
	var jarak = []
	var panjang = 0.0
	var batas = 30.0
	var tetangga = null # lajur searah di sebelahnya
	var geser_tetangga = 0.0 # letaknya, plus = di kanan
	var kiri_maks = 0.0 # sejauh apa mobil boleh bergeser saat menghindar
	var kanan_maks = 0.0
	var lawan_di_kanan = false # kalau bergeser ke kanan jauh, masuk lajur lawan arah
	var parkir = 0.0
	var tempat_parkir = [] # [jarak di lajur, mobil yang memakai atau null]
	var ujung = [] # Sambungan yang bisa diambil di akhir lajur

	func _ruas(s):
		return int(clamp(jarak.bsearch(s) - 1, 0, jarak.size() - 2))

	# Titik di lajur, digeser ke kanan sejauh "geser"
	func di(s, geser = 0.0):
		var i = _ruas(s)
		var arah = (titik[i + 1] - titik[i]).normalized()
		return titik[i] + arah * (s - jarak[i]) + Vector2(-arah.y, arah.x) * geser

	func arah_di(s):
		var i = _ruas(s)
		return (titik[i + 1] - titik[i]).normalized()

	# Letak p di lajur: [jarak di lajur, geser ke kanan]
	func cari(p):
		var hasil = [0.0, INF]
		for i in range(titik.size() - 1):
			var arah = (titik[i + 1] - titik[i]).normalized()
			var maju = clamp((p - titik[i]).dot(arah), 0.0, jarak[i + 1] - jarak[i])
			var d = p - titik[i] - arah * maju
			if d.length() < abs(hasil[1]):
				hasil = [jarak[i] + maju, d.length() * (1.0 if arah.cross(d) >= 0.0 else -1.0)]
		return hasil

class Sambungan:
	var dari = null
	var ke = null
	var titik = []
	var belok = 0 # -1 kiri, 0 lurus, 1 kanan
	var lampu = -1 # nomor arah datang di perempatan tengah, -1 = tanpa lampu merah
	var utama = false # lurus di jalan lingkar didahulukan
	var konflik = []
	var pemakai = []

var lajur = {}
var sambungan = []


func _init():
	_buat_lengan()
	_buat_lingkar()
	_sambungkan()
	_cari_konflik()


# Lajur dan sambungan saling menunjuk; diputus supaya memorinya kembali saat game diulang
func bersihkan():
	for l in lajur.values():
		l.tetangga = null
		l.ujung.clear()
		l.tempat_parkir.clear()
	for k in sambungan:
		k.konflik.clear()
		k.pemakai.clear()


func _buat(nama, sudut, jari, batas):
	var l = Lajur.new()
	l.nama = nama
	l.titik = _haluskan(sudut, jari, JARAK_TITIK)
	l.batas = batas
	var s = 0.0
	for i in range(l.titik.size()):
		if i > 0:
			s += l.titik[i].distance_to(l.titik[i - 1])
		l.jarak.append(s)
	l.panjang = s
	lajur[nama] = l
	return l


# Empat jalan ke tengah kota: tiap arah dua lajur. "luar" = dekat trotoar, "dalam" = dekat taman tengah.
func _buat_lengan():
	var data = {
		"S masuk": [Vector2(-10.59, 386), Vector2(-10.59, 50.4), -12.9, 0],
		"S keluar": [Vector2(11.01, 50.4), Vector2(11.01, 386), 12.9, 0],
		"U masuk": [Vector2(11.01, -388), Vector2(11.01, -53.2), 12.9, 0],
		"U keluar": [Vector2(-10.59, -53.2), Vector2(-10.59, -388), -12.9, 0],
		"B masuk": [Vector2(-386, -12.17), Vector2(-51.6, -12.17), -12.9, 1],
		"B keluar": [Vector2(-51.6, 9.43), Vector2(-386, 9.43), 12.9, 1],
		"T masuk": [Vector2(386, 9.43), Vector2(52.0, 9.43), 12.9, 1],
		"T keluar": [Vector2(52.0, -12.17), Vector2(386, -12.17), -12.9, 1],
	}
	for nama in data:
		var d = data[nama]
		var geser = Vector2(0, d[2]) if d[3] == 1 else Vector2(d[2], 0)
		var dalam = _buat(nama + " dalam", [d[0], d[1]], 0.0, BATAS_LENGAN)
		var luar = _buat(nama + " luar", [d[0] + geser, d[1] + geser], 0.0, BATAS_LENGAN)
		dalam.tetangga = luar
		dalam.geser_tetangga = -12.9
		dalam.kiri_maks = 20.0
		dalam.kanan_maks = 3.0
		luar.tetangga = dalam
		luar.geser_tetangga = 12.9
		luar.kiri_maks = PARKIR_PINGGIR
		luar.kanan_maks = 15.0
		_beri_parkir(luar, PARKIR_PINGGIR, 45.0, luar.panjang - 80.0)


# Jalan yang mengelilingi kota, satu lajur per arah
func _buat_lingkar():
	var data = {
		"dalam UT": [Vector2(407.9, -47), Vector2(407.9, -409.1), Vector2(48, -409.1)],
		"dalam UB": [Vector2(-48, -409.1), Vector2(-407.5, -409.1), Vector2(-407.5, -47)],
		"dalam SB": [Vector2(-407.5, 44), Vector2(-407.5, 406.3), Vector2(-48, 406.3)],
		"dalam ST": [Vector2(48, 406.3), Vector2(407.9, 406.3), Vector2(407.9, 44)],
		"luar UT": [Vector2(48, -422.1), Vector2(420.9, -422.1), Vector2(420.9, -47)],
		"luar ST": [Vector2(420.9, 44), Vector2(420.9, 419.3), Vector2(48, 419.3)],
		"luar SB": [Vector2(-48, 419.3), Vector2(-420.5, 419.3), Vector2(-420.5, 44)],
		"luar UB": [Vector2(-420.5, -47), Vector2(-420.5, -422.1), Vector2(-48, -422.1)],
	}
	for nama in data:
		var luar = nama.begins_with("luar")
		var l = _buat(nama, data[nama], 31.0 if luar else 20.0, BATAS_LINGKAR)
		l.kiri_maks = PARKIR_LUAR if luar else PARKIR_PINGGIR
		l.kanan_maks = 20.0 if luar else 18.0
		l.lawan_di_kanan = true
		var sisi = data[nama][0].distance_to(data[nama][1])
		_beri_parkir(l, l.kiri_maks, 60.0, sisi - 70.0)
		_beri_parkir(l, l.kiri_maks, sisi + 40.0, l.panjang - 80.0)


func _beri_parkir(l, geser, dari, sampai):
	l.parkir = geser
	var s = dari
	while s <= sampai:
		l.tempat_parkir.append([s, null])
		s += JARAK_PARKIR


func _sambungkan():
	# Tengah kota. Nomor lampu: 0 dari selatan, 1 dari barat, 2 dari utara, 3 dari timur
	var arah = ["S", "B", "U", "T"]
	for i in range(4):
		var dari = arah[i] + " masuk "
		_sambung(dari + "luar", arah[(i + 1) % 4] + " keluar luar", 22.0, i)
		_sambung(dari + "luar", arah[(i + 2) % 4] + " keluar luar", 0.0, i)
		_sambung(dari + "dalam", arah[(i + 2) % 4] + " keluar dalam", 0.0, i)
		_sambung(dari + "dalam", arah[(i + 3) % 4] + " keluar dalam", 38.0, i)
	# Pertigaan: [jalan ke tengah, lingkar dalam datang, dalam lanjut, luar datang, luar lanjut]
	for p in [["T", "ST", "UT", "UT", "ST"], ["U", "UT", "UB", "UB", "UT"], ["B", "UB", "SB", "SB", "UB"], ["S", "SB", "ST", "ST", "SB"]]:
		_sambung("dalam " + p[1], "dalam " + p[2], 0.0).utama = true
		_sambung("luar " + p[3], "luar " + p[4], 0.0).utama = true
		_sambung("dalam " + p[1], p[0] + " masuk luar", 20.0)
		_sambung("luar " + p[3], p[0] + " masuk dalam", 28.0)
		_sambung(p[0] + " keluar luar", "dalam " + p[2], 20.0)
		_sambung(p[0] + " keluar dalam", "luar " + p[4], 28.0)


func _sambung(dari, ke, jari, lampu = -1):
	var k = Sambungan.new()
	k.dari = lajur[dari]
	k.ke = lajur[ke]
	k.lampu = lampu
	var a = k.dari.titik[-1]
	var b = k.ke.titik[0]
	if jari == 0.0:
		k.titik = _haluskan([a, b], 0.0, 3.0)
	else:
		var u = k.dari.arah_di(INF)
		var v = k.ke.arah_di(0.0)
		k.belok = 1 if u.cross(v) > 0.0 else -1
		k.titik = _haluskan([a, a + u * (b - a).dot(u), b], jari, 3.0)
	k.dari.ujung.append(k)
	sambungan.append(k)
	return k


# Garis patah jadi deretan titik rapat, sudutnya diganti busur
func _haluskan(sudut, jari, langkah):
	var kasar = [sudut[0]]
	for i in range(1, sudut.size() - 1):
		var p = sudut[i]
		var u = (p - sudut[i - 1]).normalized()
		var v = (sudut[i + 1] - p).normalized()
		var pusat = p - u * jari + v * jari
		for n in range(11):
			var t = n / 10.0 * PI / 2.0
			kasar.append(pusat - v * jari * cos(t) + u * jari * sin(t))
	kasar.append(sudut[-1])
	var hasil = [kasar[0]]
	for i in range(1, kasar.size()):
		var a = kasar[i - 1]
		var jauh = a.distance_to(kasar[i])
		if jauh < 0.05:
			continue
		var n = int(max(1.0, round(jauh / langkah)))
		for k in range(1, n + 1):
			hasil.append(a.linear_interpolate(kasar[i], k / float(n)))
	return hasil


# Dua sambungan bentrok kalau jalurnya saling memotong atau berakhir di lajur yang sama
func _cari_konflik():
	for i in range(sambungan.size()):
		for j in range(i + 1, sambungan.size()):
			var a = sambungan[i]
			var b = sambungan[j]
			if a.dari != b.dari and a.titik[0].distance_to(b.titik[0]) < 150.0 and _bentrok(a.titik, b.titik):
				a.konflik.append(b)
				b.konflik.append(a)


func _bentrok(p, q):
	for a in p:
		for b in q:
			if a.distance_squared_to(b) < LEBAR_KONFLIK * LEBAR_KONFLIK:
				return true
	return false
