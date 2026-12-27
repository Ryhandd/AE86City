extends Reference

# Peta jalan kota besar: 5 x 5 garis jalan dari 4 kota yang disambung.
# Garis 0 dan 4 adalah jalan tepi (satu lajur per arah), garis 1 sampai 3 jalan besar (dua lajur per arah).
# Titik temunya: 9 perempatan berlampu merah, 12 pertigaan di tepi, dan 4 tikungan di pojok.
# Lalu lintasnya di kiri. Semua titik memakai Vector2(x, z) dunia.

const GX = [-431.275, 0.21, 431.695, 863.18, 1294.665] # barat ke timur
const GZ = [-1295.825, -864.34, -432.855, -1.37, 430.115] # utara ke selatan
const DALAM = 10.8 # jarak lajur dari garis tengah jalan
const LUAR = 23.7
const TEPI_DALAM = 23.8 # jalan tepi: jarak lajur dari ujung kota
const TEPI_LUAR = 10.8
const UJUNG = 51.8 # lajur berhenti sejauh ini dari tengah perempatan
const UJUNG_T = 45.0
const JARAK_TITIK = 6.0
const BATAS_BESAR = 30.0 # satuan per detik, sekitar 40 km/jam
const BATAS_TEPI = 36.0 # sekitar 49 km/jam
const PARKIR_PINGGIR = 7.8 # dari tengah lajur ke tempat parkir di sebelah kirinya
const PARKIR_LUAR = 5.9 # lajur terluar mepet pagar kota
const JARAK_PARKIR = 30.0
const LEBAR_KONFLIK = 5.8
# Pertigaan di tepi, berurutan berlawanan jarum jam mulai dari timur sebelah selatan
const TEPI = [
	Vector2(4, 3), Vector2(4, 2), Vector2(4, 1), Vector2(3, 0), Vector2(2, 0), Vector2(1, 0),
	Vector2(0, 1), Vector2(0, 2), Vector2(0, 3), Vector2(1, 4), Vector2(2, 4), Vector2(3, 4)
]
const ARAH = [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)] # selatan, barat, utara, timur

class Lajur:
	var nama = ""
	var titik = []
	var jarak = []
	var panjang = 0.0
	var batas = 30.0
	var kotak = Rect2()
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
	var simpang = -1 # nomor perempatan, -1 = pertigaan tanpa lampu merah
	var lampu = -1 # nomor arah datang: 0 dari selatan, 1 dari barat, 2 dari utara, 3 dari timur
	var utama = false # lurus di jalan tepi didahulukan
	var konflik = []
	var pemakai = []

var lajur = {}
var sambungan = []


func _init():
	_buat_jalan_besar()
	_buat_jalan_tepi()
	_sambungkan()


# Lajur dan sambungan saling menunjuk; diputus supaya memorinya kembali saat game diulang
func bersihkan():
	for l in lajur.values():
		l.tetangga = null
		l.ujung.clear()
		l.tempat_parkir.clear()
	for k in sambungan:
		k.konflik.clear()
		k.pemakai.clear()


# ---------------------------------------------------------------- simpul (dipakai juga oleh balapan dan peta)

static func letak(simpul):
	return Vector2(GX[int(simpul.x)], GZ[int(simpul.y)])


static func di_tepi(simpul):
	return simpul.x == 0 or simpul.x == 4 or simpul.y == 0 or simpul.y == 4


# Tengah aspal di simpul. Jalan tepi tidak persis di ujung kota.
static func tengah_jalan(simpul):
	var p = letak(simpul)
	var masuk = (TEPI_DALAM + TEPI_LUAR) / 2.0
	if simpul.x == 0 or simpul.x == 4:
		p.x += masuk if simpul.x == 0 else -masuk
	if simpul.y == 0 or simpul.y == 4:
		p.y += masuk if simpul.y == 0 else -masuk
	return p


static func simpul_terdekat(p):
	var hasil = Vector2()
	for i in range(5):
		if abs(p.x - GX[i]) < abs(p.x - GX[int(hasil.x)]):
			hasil.x = i
		if abs(p.y - GZ[i]) < abs(p.y - GZ[int(hasil.y)]):
			hasil.y = i
	return hasil


# ---------------------------------------------------------------- lajur

func _buat(nama, sudut, jari, batas):
	var l = Lajur.new()
	l.nama = nama
	l.titik = _haluskan(sudut, jari, JARAK_TITIK)
	l.batas = batas
	var s = 0.0
	l.kotak = Rect2(l.titik[0], Vector2())
	for i in range(l.titik.size()):
		if i > 0:
			s += l.titik[i].distance_to(l.titik[i - 1])
		l.jarak.append(s)
		l.kotak = l.kotak.expand(l.titik[i])
	l.kotak = l.kotak.grow(20.0)
	l.panjang = s
	lajur[nama] = l
	return l


func _nama(dari, ke, jenis):
	return "%d,%d > %d,%d %s" % [dari.x, dari.y, ke.x, ke.y, jenis]


func _buat_jalan_besar():
	for i in range(1, 4):
		for j in range(4):
			for balik in [false, true]:
				_dua_lajur(Vector2(i, j + int(balik)), Vector2(i, j + int(not balik)))
				_dua_lajur(Vector2(j + int(balik), i), Vector2(j + int(not balik), i))


# "luar" = dekat trotoar, "dalam" = dekat tengah jalan
func _dua_lajur(dari, ke):
	var a = letak(dari)
	var b = letak(ke)
	var u = (b - a).normalized()
	a += u * (UJUNG_T if di_tepi(dari) else UJUNG)
	b -= u * (UJUNG_T if di_tepi(ke) else UJUNG)
	var kiri = Vector2(u.y, -u.x)
	var dalam = _buat(_nama(dari, ke, "dalam"), [a + kiri * DALAM, b + kiri * DALAM], 0.0, BATAS_BESAR)
	var luar = _buat(_nama(dari, ke, "luar"), [a + kiri * LUAR, b + kiri * LUAR], 0.0, BATAS_BESAR)
	dalam.tetangga = luar
	dalam.geser_tetangga = DALAM - LUAR
	dalam.kiri_maks = 20.0
	dalam.kanan_maks = 3.0
	luar.tetangga = dalam
	luar.geser_tetangga = LUAR - DALAM
	luar.kiri_maks = PARKIR_PINGGIR
	luar.kanan_maks = 15.0
	_beri_parkir(luar, PARKIR_PINGGIR, 45.0, luar.panjang - 80.0)


# Titik di jalan tepi sejajar pertigaan t, sejauh "masuk" dari ujung kota
func _di_tepi(t, masuk):
	var p = letak(t)
	if t.x == 0 or t.x == 4:
		p.x += masuk if t.x == 0 else -masuk
	else:
		p.y += masuk if t.y == 0 else -masuk
	return p


# Arah berlawanan jarum jam di sisi tempat pertigaan t
func _arah_tepi(t):
	if t.x == 4:
		return Vector2(0, -1)
	if t.y == 0:
		return Vector2(-1, 0)
	return Vector2(0, 1) if t.x == 0 else Vector2(1, 0)


func _buat_jalan_tepi():
	for n in range(12):
		var a = TEPI[n]
		var b = TEPI[(n + 1) % 12]
		for luar in [false, true]:
			var masuk = TEPI_LUAR if luar else TEPI_DALAM
			var sudut = [_di_tepi(a, masuk) + _arah_tepi(a) * UJUNG_T, _di_tepi(b, masuk) - _arah_tepi(b) * UJUNG_T]
			if _arah_tepi(a) != _arah_tepi(b):
				var p = sudut[0]
				var q = sudut[1]
				sudut.insert(1, Vector2(p.x, q.y) if _arah_tepi(a).x == 0 else Vector2(q.x, p.y))
			if luar: # lajur luar berlawanan arah
				sudut.invert()
			var l = _buat(_nama(b, a, "tepi") if luar else _nama(a, b, "tepi"), sudut, 31.0 if luar else 20.0, BATAS_TEPI)
			l.kiri_maks = PARKIR_LUAR if luar else PARKIR_PINGGIR
			l.kanan_maks = 20.0 if luar else 18.0
			l.lawan_di_kanan = true
			var sisi = sudut[0].distance_to(sudut[1])
			_beri_parkir(l, l.kiri_maks, 60.0, sisi - 70.0)
			if sudut.size() > 2:
				_beri_parkir(l, l.kiri_maks, sisi + 40.0, l.panjang - 80.0)


func _beri_parkir(l, geser, dari, sampai):
	l.parkir = geser
	var s = dari
	while s <= sampai:
		l.tempat_parkir.append([s, null])
		s += JARAK_PARKIR


# ---------------------------------------------------------------- persimpangan

func _sambungkan():
	var pola = []
	for j in range(1, 4):
		for i in range(1, 4):
			var di_sini = Vector2(i, j)
			var kelompok = []
			for n in range(4):
				var masuk = [di_sini + ARAH[n], di_sini]
				var kiri = [di_sini, di_sini + ARAH[(n + 1) % 4]]
				var lurus = [di_sini, di_sini + ARAH[(n + 2) % 4]]
				var kanan = [di_sini, di_sini + ARAH[(n + 3) % 4]]
				for d in [["luar", kiri, "luar", 22.0], ["luar", lurus, "luar", 0.0], ["dalam", lurus, "dalam", 0.0], ["dalam", kanan, "dalam", 38.0]]:
					var k = _sambung(_nama(masuk[0], masuk[1], d[0]), _nama(d[1][0], d[1][1], d[2]), d[3])
					k.lampu = n
					k.simpang = (j - 1) * 3 + i - 1
					kelompok.append(k)
			pola = _pasang_konflik(kelompok, pola)
	pola = []
	for n in range(12):
		var t = TEPI[n]
		var sebelum = TEPI[(n + 11) % 12]
		var sesudah = TEPI[(n + 1) % 12]
		var masuk_kota = t + Vector2(sign(2 - t.x), 0) if t.x == 0 or t.x == 4 else t + Vector2(0, sign(2 - t.y))
		var kelompok = [
			_sambung(_nama(sebelum, t, "tepi"), _nama(t, sesudah, "tepi"), 0.0),
			_sambung(_nama(sesudah, t, "tepi"), _nama(t, sebelum, "tepi"), 0.0),
			_sambung(_nama(sebelum, t, "tepi"), _nama(t, masuk_kota, "luar"), 20.0),
			_sambung(_nama(sesudah, t, "tepi"), _nama(t, masuk_kota, "dalam"), 28.0),
			_sambung(_nama(masuk_kota, t, "luar"), _nama(t, sesudah, "tepi"), 20.0),
			_sambung(_nama(masuk_kota, t, "dalam"), _nama(t, sebelum, "tepi"), 28.0),
		]
		kelompok[0].utama = true
		kelompok[1].utama = true
		pola = _pasang_konflik(kelompok, pola)


func _sambung(dari, ke, jari):
	var k = Sambungan.new()
	k.dari = lajur[dari]
	k.ke = lajur[ke]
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


# Dua sambungan bentrok kalau jalurnya saling memotong atau berakhir di lajur yang sama.
# Semua perempatan bentuknya sama (begitu juga pertigaan), jadi cukup dihitung sekali lalu dipakai ulang.
func _pasang_konflik(kelompok, pola):
	if pola.empty():
		for i in range(kelompok.size()):
			for j in range(i + 1, kelompok.size()):
				if kelompok[i].dari != kelompok[j].dari and _bentrok(kelompok[i].titik, kelompok[j].titik):
					pola.append([i, j])
	for p in pola:
		kelompok[p[0]].konflik.append(kelompok[p[1]])
		kelompok[p[1]].konflik.append(kelompok[p[0]])
	return pola


func _bentrok(p, q):
	for a in p:
		for b in q:
			if a.distance_squared_to(b) < LEBAR_KONFLIK * LEBAR_KONFLIK:
				return true
	return false
