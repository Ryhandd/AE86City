extends RigidBody

# Satu mobil NPC. Biasanya mode KINEMATIC: menyetir sendiri mengikuti jalur dengan roda depan yang
# benar-benar berbelok (model sepeda). Kalau ditabrak, berubah jadi RIGID supaya terpental sesuai
# fisika, lalu kembali ke jalur setelah berhenti.

const SKALA = 2.66 # unit per meter, sama dengan AE86
const TINGGI = 1.526 # tinggi titik tengah mobil saat keempat ban di aspal
const PERCEPATAN = 5.0
const REM = 8.0
const REM_DARURAT = 24.0
const SETIR_MAKS = 0.62
const JARI = 2.55 # mobil dianggap tiga lingkaran berderet
const BAGIAN = [-3.3, 0.0, 3.3]
const CELAH = 5.4 # jarak samping terkecil supaya dua mobil bisa berpapasan
const JAUH_LIHAT = 62.0
const RUANG_PUTAR = 17.0 # jarak berhenti dari halangan yang tidak akan pergi, cukup untuk keluar ke samping

enum {JALAN, PARKIR, MUNDUR, TERPENTAL, MOGOK}

var lalin = null # node "lalu lintas"
var keadaan = JALAN
var tengah = Vector2()
var arah = Vector2(0, 1)
var kecepatan = Vector2()
var jari = JARI
var bagian = BAGIAN
var lama_diam = 0.0

var laju = 0.0
var setir = 0.0
var as_belakang = 3.4 # dari titik tengah ke as belakang
var sumbu = 6.9 # jarak as depan ke as belakang
var watak = 1.0

var lajur = null
var sambungan = null
var tempat = null # tempat parkir yang dituju atau dipakai
var mau_pindah = false
var sisa_pindah = 0.0
var arah_pindah = 0

# Rute: titik-titik di depan mobil, jaraknya, dan laju yang aman di tiap titik
var titik = []
var jarak = []
var aman = []
var indeks = 0
var s = 0.0
var i_garis = -1 # titik garis berhenti (awal sambungan)
var i_lepas = -1 # titik akhir sambungan
var s_parkir = INF

var celah_depan = INF
var laju_depan = 0.0
var jaga_jarak = 3.2
var halangan = null
var laju_boleh = 0.0
var boleh_masuk = false
var percepatan = 0.0
var waktu = 0.0
var lama_macet = 0.0
var minta_mundur = false # terjepit, minta mobil di belakang ikut mundur
var hitung = 0
var tunda = 0.0
var sisa_pikir = 0.0

var roda = []
var roda_awal = []
var putaran = 0.0
var bahan = null
var lampu_lalu = Plane()
var badan = null


func siapkan(model, nomor):
	badan = model
	add_child(model)
	bahan = ShaderMaterial.new()
	bahan.shader = preload("res://cahaya.shader")
	bahan.set_shader_param("albedo", Color.white)
	bahan.set_shader_param("pakai_warna", 1.0)
	model.get_node("body").material_override = bahan
	for nama in ["roda_fl", "roda_fr", "roda_bl", "roda_br"]:
		var r = model.get_node(nama)
		r.material_override = lalin.bahan_roda
		roda.append(r)
		roda_awal.append(r.transform.basis)
	as_belakang = -roda[2].translation.z
	sumbu = roda[0].translation.z + as_belakang
	hitung = nomor
	sisa_pikir = nomor % 6 / 60.0
	watak = rand_range(0.85, 1.08)
	mode = MODE_KINEMATIC


# Taruh di lajur pada jarak tertentu
func taruh(l, di_s, parkir = null):
	keadaan = JALAN if parkir == null else PARKIR
	mode = MODE_KINEMATIC
	_lepas_semua()
	lajur = l
	tempat = parkir
	var geser = 0.0
	if parkir != null:
		parkir[1] = self
		geser = -l.parkir
		waktu = rand_range(3.0, 45.0)
	arah = l.arah_di(di_s)
	tengah = l.di(di_s, geser)
	laju = 0.0 if parkir != null else l.batas * 0.6
	setir = 0.0
	lama_macet = 0.0
	lama_diam = 0.0
	mau_pindah = false
	sisa_pindah = 0.0
	if parkir == null:
		_masuk_lajur(l)
	_pasang()


func _lepas_semua():
	if sambungan != null:
		sambungan.pemakai.erase(self)
		sambungan = null
	if tempat != null:
		tempat[1] = null
		tempat = null
	s_parkir = INF


func _as():
	return tengah - arah * as_belakang


# ---------------------------------------------------------------- rute

# Isi rute dari lajur. Kalau mobil sedang di luar garis tengah, rutenya kembali pelan-pelan.
func _masuk_lajur(l, panjang_kembali = 30.0):
	lajur = l
	var letak = l.cari(_as())
	titik = []
	var awal = letak[0]
	var geser = letak[1]
	var kembali = max(panjang_kembali, abs(geser) * 3.0)
	var d = awal
	while d < l.panjang - 2.0:
		titik.append(l.di(d, geser * (1.0 - smoothstep(0.0, kembali, d - awal))))
		d += 4.0
	titik.append(l.di(l.panjang, 0.0))
	i_garis = -1
	i_lepas = -1
	indeks = 0
	_ukur()


func _rencanakan():
	mau_pindah = false
	if randf() < lalin.PELUANG_PARKIR and _pilih_parkir():
		return
	mau_pindah = lajur.tetangga != null and randf() < 0.4


func _ukur():
	jarak = [0.0]
	for i in range(1, titik.size()):
		jarak.append(jarak[i - 1] + titik[i].distance_to(titik[i - 1]))
	# Makin tajam tikungannya, makin pelan
	var paling = lajur.batas * watak
	aman = [paling]
	for i in range(1, titik.size() - 1):
		var a = titik[i] - titik[i - 1]
		var b = titik[i + 1] - titik[i]
		var belok = abs(a.angle_to(b))
		aman.append(min(paling, sqrt(8.0 * (a.length() + b.length()) * 0.5 / belok)) if belok > 0.004 else paling)
	aman.append(paling)
	s = _letak()


# Jarak as belakang di rute
func _letak():
	var p = _as()
	while true:
		var a = titik[indeks]
		var ruas = titik[indeks + 1] - a
		var panjang = max(0.01, ruas.length())
		var maju = (p - a).dot(ruas) / panjang
		if maju > panjang and indeks < titik.size() - 2:
			indeks += 1
		elif maju < 0.0 and indeks > 0 and keadaan == MUNDUR:
			indeks -= 1
		else:
			return jarak[indeks] + maju
	return 0.0


func _di_rute(pada):
	var i = indeks
	while i < jarak.size() - 2 and jarak[i + 1] < pada:
		i += 1
	var arah_ruas = (titik[i + 1] - titik[i]).normalized()
	return titik[i] + arah_ruas * (pada - jarak[i])


# Bengkokkan rute ke samping (plus = kanan): mulai di a, penuh di b, kembali dari c sampai d
func _bengkok(a, b, c, d, geser):
	var baru = titik.duplicate()
	for i in range(titik.size()):
		if jarak[i] <= a or jarak[i] >= d:
			continue
		var arah_sini = (titik[min(i + 1, titik.size() - 1)] - titik[max(i - 1, 0)]).normalized()
		var kuat = smoothstep(a, b, jarak[i]) * (1.0 - (smoothstep(c, d, jarak[i]) if d < INF else 0.0))
		baru[i] = titik[i] + Vector2(-arah_sini.y, arah_sini.x) * geser * kuat
	return baru


func _pilih_sambungan():
	sambungan = lajur.ujung[randi() % lajur.ujung.size()]
	boleh_masuk = false
	i_garis = titik.size() - 1
	for i in range(1, sambungan.titik.size()):
		titik.append(sambungan.titik[i])
	i_lepas = titik.size() - 1
	var d = 6.0
	while d < 70.0:
		titik.append(sambungan.ke.di(d))
		d += 6.0
	_ukur()


# ---------------------------------------------------------------- parkir

func _pilih_parkir():
	var dari = lajur.cari(tengah)[0] + 70.0
	var pilihan = []
	for t in lajur.tempat_parkir:
		if t[1] == null and t[0] > dari and lalin.kosong(lajur.di(t[0], -lajur.parkir), 12.0, self):
			pilihan.append(t)
	if pilihan.empty():
		return false
	tempat = pilihan[randi() % pilihan.size()]
	tempat[1] = self
	s_parkir = s + tempat[0] - lajur.cari(tengah)[0]
	titik = _bengkok(s_parkir - 38.0, s_parkir - 8.0, INF, INF, -lajur.parkir)
	_ukur()
	return true


func _keluar_parkir():
	# Tunggu sampai lajur di sebelahnya kosong
	if not lalin.lajur_kosong(lajur, lajur.cari(tengah)[0], 60.0, 22.0, self):
		waktu = 0.6
		return
	keadaan = JALAN
	s_parkir = INF
	_masuk_lajur(lajur, 26.0)
	mau_pindah = false
	arah_pindah = 1
	sisa_pindah = 26.0
	tempat[1] = null
	tempat = null


# ---------------------------------------------------------------- melihat sekitar

# Halangan terdekat di sepanjang rute: [celah dari bemper depan, laju menjauh, benda, geser terkecil, geser terbesar]
func _cari_halangan(rute, ukuran, sampai):
	var hasil = [INF, 0.0, null, INF, -INF]
	var depan = s + as_belakang + 5.8
	for o in lalin.benda:
		if o == self:
			continue
		var ke_sana = o.tengah - tengah
		if ke_sana.length_squared() > (sampai + 12.0) * (sampai + 12.0) or ke_sana.dot(arah) < -8.0:
			continue
		var letak = _proyeksi(rute, ukuran, o.tengah, sampai)
		# Yang sedang menyalakan sein untuk masuk lajur ini diberi jalan
		var batas_samping = JARI + o.jari + (3.0 if o.sisa_pindah > 0.0 and ke_sana.dot(arah) > 9.0 else 0.25)
		if abs(letak[1]) > batas_samping + 4.0:
			continue
		var kiri = INF
		var kanan = -INF
		var terdekat = INF
		for b in o.bagian:
			var l = letak if b == 0.0 else _proyeksi(rute, ukuran, o.tengah + o.arah * b, sampai)
			if l[0] < s + as_belakang + 2.0: # di samping atau di belakang
				continue
			kiri = min(kiri, l[1])
			kanan = max(kanan, l[1])
			if abs(l[1]) < batas_samping:
				terdekat = min(terdekat, l[0] - o.jari - depan)
		if terdekat < hasil[0]:
			hasil = [terdekat, o.kecepatan.dot(letak[2]), o, kiri, kanan]
	return hasil


func _proyeksi(rute, ukuran, p, sampai):
	var terbaik = INF
	var hasil = [0.0, INF, arah]
	for i in range(indeks, rute.size() - 1):
		if ukuran[i] > s + sampai:
			break
		var ruas = rute[i + 1] - rute[i]
		var panjang = max(0.01, ruas.length())
		var u = ruas / panjang
		var maju = clamp((p - rute[i]).dot(u), 0.0, panjang)
		var d = p - rute[i] - u * maju
		var jauh = d.length_squared()
		if jauh < terbaik:
			terbaik = jauh
			hasil = [ukuran[i] + maju, sqrt(jauh) * (1.0 if u.cross(d) >= 0.0 else -1.0), u]
	return hasil


# Dijalankan 10 kali per detik
func _pikir():
	var h = _cari_halangan(titik, jarak, JAUH_LIHAT)
	celah_depan = h[0]
	laju_depan = max(0.0, h[1])
	halangan = h[2]

	laju_boleh = lajur.batas * watak
	var i = indeks
	while i < aman.size() and jarak[i] < s + 70.0:
		laju_boleh = min(laju_boleh, sqrt(aman[i] * aman[i] + 9.0 * max(0.0, jarak[i] - s)))
		i += 1

	if sambungan == null:
		var sisa = jarak[-1] - s
		if mau_pindah and sisa > 130.0:
			_coba_pindah()
		elif sisa < 80.0 and s_parkir == INF:
			_pilih_sambungan()
	else:
		_cek_garis()
	if laju > 1.0:
		minta_mundur = false
	if halangan != null and halangan.minta_mundur and celah_depan < 14.0:
		_coba_mundur(16.0)
	else:
		_cek_macet(h)


func _coba_pindah():
	var baru = lajur.tetangga
	var letak = lajur.cari(tengah)[0]
	if laju < 8.0 or not lalin.lajur_kosong(baru, letak, 28.0, 34.0, self):
		return
	arah_pindah = int(sign(lajur.geser_tetangga))
	mau_pindah = false
	sisa_pindah = max(50.0, laju * 2.4)
	_masuk_lajur(baru, sisa_pindah)


# Garis berhenti: lampu merah, mobil lain yang sedang menyeberang, atau jalan di depannya penuh
func _cek_garis():
	var sisa = jarak[i_garis] - (s + as_belakang + 5.8)
	if sisa < -1.5:
		boleh_masuk = true
		return
	var jarak_rem = laju * laju / (2.0 * REM)
	if sisa > jarak_rem + 22.0:
		return
	var boleh = lalin.boleh_lewat(sambungan, self, sisa, sisa < jarak_rem)
	if boleh and not self in sambungan.pemakai:
		sambungan.pemakai.append(self)
	elif not boleh and boleh_masuk:
		sambungan.pemakai.erase(self)
	boleh_masuk = boleh


# Ada yang berhenti menghalangi jalan (misalnya AE86 ditinggal di tengah jalan): cari celah di sampingnya
func _cek_macet(h):
	var buntu = halangan != null and halangan.mengalah() and celah_depan < 48.0
	if buntu and s_parkir != INF:
		if s + as_belakang + 5.8 + celah_depan > s_parkir + 9.0:
			return
		# Halangannya ada sebelum tempat parkir: batal parkir, lewati dulu
		_lepas_semua()
		_masuk_lajur(lajur)
	jaga_jarak = 3.2
	if not buntu:
		lama_macet = 0.0
		return
	jaga_jarak = clamp(celah_depan, 3.2, RUANG_PUTAR) # jangan merayap makin dekat
	lama_macet += 0.1
	if lama_macet < 0.5:
		return
	lama_macet = 0.0 # coba lagi setengah detik kemudian
	var pilihan = [h[4] + CELAH + 0.5, h[3] - CELAH - 0.5]
	if abs(pilihan[1]) < abs(pilihan[0]):
		pilihan.invert()
	for geser in pilihan:
		if geser > lajur.kanan_maks or geser < -lajur.kiri_maks:
			continue
		var butuh = 9.0 + abs(geser) * 1.1
		if celah_depan < butuh - 1.0:
			_coba_mundur(RUANG_PUTAR + 1.0 - celah_depan)
			return
		var mulai = s + as_belakang + 5.8 + celah_depan
		var rute = _bengkok(s + 1.0, mulai - 4.0, mulai + 16.0, mulai + 44.0, geser)
		if _cari_halangan(rute, jarak, 60.0)[0] < celah_depan + 22.0:
			continue
		if geser > 3.0 and lajur.lawan_di_kanan and not lalin.lawan_kosong(self, 130.0):
			continue
		titik = rute
		arah_pindah = int(sign(geser))
		sisa_pindah = 40.0
		_ukur()
		halangan = null
		celah_depan = INF
		return


func _coba_mundur(sejauh):
	if laju > 0.3:
		return
	minta_mundur = not lalin.kosong(tengah - arah * 13.0, 7.0, self)
	if not minta_mundur:
		keadaan = MUNDUR
		waktu = 5.0
		celah_depan = sejauh


# Dibaca mobil lain: apakah benda ini boleh dilewati dari samping?
func mengalah():
	return keadaan == MOGOK or keadaan == TERPENTAL or keadaan == PARKIR


# ---------------------------------------------------------------- bergerak

func _physics_process(delta):
	# Mobil yang jauh dari kamera dihitung lebih jarang supaya ringan di HP
	hitung += 1
	tunda += delta
	if keadaan != TERPENTAL and hitung % lalin.jarang(tengah) != 0:
		return
	delta = tunda
	tunda = 0.0
	match keadaan:
		TERPENTAL, MOGOK:
			_terseret(delta)
		PARKIR:
			waktu -= delta
			if waktu <= 0.0:
				_keluar_parkir()
			_cek_ditabrak()
		_:
			if keadaan == MUNDUR:
				_mundur(delta)
			else:
				sisa_pikir -= delta
				if sisa_pikir <= 0.0:
					sisa_pikir += 0.1
					_pikir()
				_maju(delta)
			_cek_ditabrak()
	_atur_lampu()


# Rumus "ikuti mobil depan": halus saat mendekat, dan jaraknya melebar kalau makin kencang
func _ikuti(celah, laju_target, jaga):
	var ingin = jaga + max(0.0, laju * 1.0 + laju * (laju - laju_target) / (2.0 * sqrt(PERCEPATAN * REM)))
	return PERCEPATAN * (1.0 - pow(ingin / max(celah, 0.3), 2.0))


func _maju(delta):
	var a = PERCEPATAN * (1.0 - pow(laju / max(laju_boleh, 0.5), 4.0))
	if laju > laju_boleh:
		a = max(-REM, (laju_boleh - laju) * 3.0)
	if celah_depan < INF:
		celah_depan -= (laju - laju_depan) * delta
		a = min(a, _ikuti(celah_depan, laju_depan, jaga_jarak))
	if sambungan != null and not boleh_masuk:
		a = min(a, _ikuti(jarak[i_garis] - (s + as_belakang + 5.8) + 2.2, 0.0, 3.2))
	if s_parkir != INF:
		var sisa = s_parkir - (s + as_belakang)
		var pelan = sqrt(2.0 * 3.5 * max(0.0, sisa))
		if laju > pelan:
			a = min(a, (pelan - laju) * 8.0)
		if sisa < 0.35 or (laju < 0.4 and sisa < 1.5):
			keadaan = PARKIR
			waktu = rand_range(12.0, 45.0)
			laju = 0.0
			kecepatan = Vector2.ZERO
			return
	percepatan = lerp(percepatan, clamp(a, -REM_DARURAT, PERCEPATAN), 0.25 if a > -REM else 1.0)
	laju = max(0.0, laju + percepatan * delta)
	lama_diam = lama_diam + delta if laju < 0.3 else 0.0
	if laju < 0.02 and setir == 0.0:
		kecepatan = Vector2.ZERO
		return
	sisa_pindah -= laju * delta

	# Setir diarahkan ke titik di depan; roda depan yang membelokkan mobil
	var pandang = clamp(5.5 + laju * 0.33, 6.5, 16.0)
	var sasaran = _di_rute(s + pandang) - _as()
	var kiri = Vector2(arah.y, -arah.x)
	var ingin = atan(2.0 * sumbu * sasaran.dot(kiri) / max(1.0, sasaran.length_squared()))
	setir = move_toward(setir, clamp(ingin, -SETIR_MAKS, SETIR_MAKS), 1.6 * delta)
	_geser(delta)
	s = _letak()
	if i_lepas >= 0 and s > jarak[i_lepas] + 3.0:
		var l = sambungan.ke
		sambungan.pemakai.erase(self)
		sambungan = null
		_masuk_lajur(l)
		_rencanakan()
	elif lama_diam > 90.0 and lalin.tak_terlihat(tengah):
		lalin.pindahkan(self) # jaga-jaga kalau benar-benar buntu


func _mundur(delta):
	waktu -= delta
	setir = move_toward(setir, 0.0, 2.0 * delta)
	var lanjut = celah_depan > 0.0 and waktu > 0.0 and lalin.kosong(tengah - arah * 11.0, 6.0, self)
	laju = move_toward(laju, -4.0 if lanjut else 0.0, PERCEPATAN * delta)
	celah_depan += laju * delta
	percepatan = 0.0
	_geser(delta)
	s = _letak()
	if not lanjut and laju > -0.1:
		laju = 0.0
		keadaan = JALAN
		celah_depan = 0.5
		jaga_jarak = RUANG_PUTAR


func _geser(delta):
	var belakang = _as() + arah * laju * delta
	arah = arah.rotated(-laju / sumbu * tan(setir) * delta).normalized()
	tengah = belakang + arah * as_belakang
	kecepatan = arah * laju
	_pasang()
	putaran = fmod(putaran + laju * delta / 0.82, TAU)
	if lalin.dekat_kamera(tengah, 140.0):
		var gulir = Basis(Vector3.RIGHT, putaran)
		var belok = Basis(Vector3.UP, setir)
		for i in range(4):
			roda[i].transform.basis = (belok * gulir if i < 2 else gulir) * roda_awal[i]
		# Bodi menunduk sedikit saat mengerem dan miring saat menikung
		var miring = clamp(laju * laju / sumbu * tan(setir) * 0.0016, -0.03, 0.03)
		badan.rotation = badan.rotation.linear_interpolate(Vector3(clamp(-percepatan * 0.0022, -0.012, 0.022), 0, miring), 0.12)


func _pasang():
	global_transform = Transform(Basis(Vector3.UP, atan2(arah.x, arah.y)), Vector3(tengah.x, TINGGI, tengah.y))


# ---------------------------------------------------------------- tabrakan

func _cek_ditabrak():
	for o in lalin.penabrak:
		if o == self:
			continue
		var ke_sini = tengah - o.tengah
		if ke_sini.length_squared() > 400.0:
			continue
		var mendekat = (o.kecepatan - kecepatan).dot(ke_sini.normalized())
		if mendekat < 3.0:
			continue
		var celah = INF
		for a in BAGIAN:
			for b in o.bagian:
				celah = min(celah, (tengah + arah * a).distance_to(o.tengah + o.arah * b))
		if celah - JARI - o.jari < mendekat * 0.05 + 0.2:
			_terpental()
			return


# Beberapa saat sebelum bersentuhan, serahkan mobil ke mesin fisika
func _terpental():
	_lepas_semua()
	keadaan = TERPENTAL
	waktu = 0.0
	mode = MODE_RIGID
	sleeping = false
	linear_velocity = Vector3(kecepatan.x, 0.0, kecepatan.y)
	angular_velocity = Vector3.ZERO
	laju = 0.0
	percepatan = 0.0
	setir = 0.0


func _terseret(delta):
	var b = global_transform.basis
	var o = global_transform.origin
	tengah = Vector2(o.x, o.z)
	arah = Vector2(b.z.x, b.z.z).normalized()
	kecepatan = Vector2(linear_velocity.x, linear_velocity.z)
	waktu = waktu + delta if linear_velocity.length() < 0.6 or sleeping else 0.0
	if keadaan == TERPENTAL and waktu > 1.2:
		if b.y.y < 0.95 or abs(o.y - TINGGI) > 0.6 or not _pulih():
			keadaan = MOGOK
	elif keadaan == MOGOK and waktu > 8.0 and lalin.tak_terlihat(tengah):
		lalin.pindahkan(self)
	elif o.y < -10.0:
		lalin.pindahkan(self)


# Kembali ke jalur terdekat yang searah
func _pulih():
	var terbaik = 13.0
	var pilih = null
	for l in lalin.jalur.lajur.values():
		if not l.kotak.has_point(tengah):
			continue
		var letak = l.cari(_as())
		if letak[0] > 1.0 and letak[0] < l.panjang - 20.0 and abs(letak[1]) < terbaik and l.arah_di(letak[0]).dot(arah) > 0.35:
			terbaik = abs(letak[1])
			pilih = l
	for k in lalin.jalur.sambungan:
		if k.titik[0].distance_to(tengah) > 130.0:
			continue
		for i in range(k.titik.size() - 2):
			var d = k.titik[i].distance_to(_as())
			if d < min(terbaik, 7.0) and (k.titik[i + 1] - k.titik[i]).normalized().dot(arah) > 0.6:
				terbaik = d
				pilih = [k, i]
	if pilih == null:
		return false
	keadaan = JALAN
	mode = MODE_KINEMATIC
	lama_macet = 0.0
	sisa_pindah = 0.0
	if pilih is Array:
		sambungan = pilih[0]
		sambungan.pemakai.append(self)
		boleh_masuk = true
		lajur = sambungan.ke
		titik = [_as()]
		for i in range(pilih[1] + 2, sambungan.titik.size()):
			titik.append(sambungan.titik[i])
		i_garis = 0
		i_lepas = titik.size() - 1
		var d = 6.0
		while d < 70.0:
			titik.append(sambungan.ke.di(d))
			d += 6.0
		indeks = 0
		_ukur()
	else:
		_masuk_lajur(pilih)
	_pasang()
	return true


# ---------------------------------------------------------------- lampu

func _atur_lampu():
	var kedip = 1.0 if fmod(lalin.waktu + watak * 7.0, 0.8) < 0.42 else 0.0
	var kiri = false
	var kanan = false
	var rem = laju < 0.2 or percepatan < -1.6
	match keadaan:
		TERPENTAL, MOGOK:
			kiri = true
			kanan = true
			rem = keadaan == TERPENTAL
		PARKIR:
			rem = false
			kanan = waktu < 2.0
		_:
			if sisa_pindah > 0.0:
				kiri = arah_pindah < 0
				kanan = arah_pindah > 0
			elif s_parkir != INF:
				kiri = s_parkir - s < 75.0
			elif sambungan != null:
				kiri = sambungan.belok < 0
				kanan = sambungan.belok > 0
	var baru = Plane(1.3 if rem else 0.0, kedip * 1.6 if kiri else 0.0, kedip * 1.6 if kanan else 0.0, 0.0 if keadaan == PARKIR and waktu > 2.0 else 0.7)
	if baru != lampu_lalu:
		lampu_lalu = baru
		bahan.set_shader_param("lampu", baru)
