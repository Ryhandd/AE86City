extends Reference

# Mesin 4A-GE (inline-4, 1587 cc) dan girboks T50 5 percepatan milik AE86.
# Semua angka di sini satuan asli: Nm, rpm, meter/detik, Newton.
# Puncak: 149 Nm di 5200 rpm dan 130 PS di 6600 rpm.

signal distarter

const TORSI = [
	[0, 55.0], [1000, 95.0], [2000, 115.0], [3000, 128.0], [4000, 139.0], [4800, 147.0],
	[5200, 149.0], [6000, 144.5], [6600, 138.3], [7000, 129.5], [7500, 114.0], [8200, 80.0]
]
const GIGI = [3.587, 2.022, 1.384, 1.0, 0.861]
const GIGI_MUNDUR = 3.48
const GARDAN = 4.3
const JARI_BAN = 0.289 # ban 185/60R14

const RPM_LANGSAM = 850.0
const RPM_MERAH = 7500.0
const RPM_BATAS = 7700.0
const RPM_MATI = 400.0
const KE_RPM = 60.0 / TAU

const INERSIA = 0.14 # kruk as + roda gila, kg m2
const KOPLING_MAKS = 240.0 # torsi yang sanggup dipegang kopling, Nm
const EFISIENSI = 0.9
const TRAKSI = 5500.0 # N, lewat dari ini ban belakang selip
const LAMA_PINDAH = 0.25 # detik, saat koplingnya dikerjakan otomatis
const PECAHAN = 4

var otomatis = false
var hidup = false
var gigi = 0 # -1 = R, 0 = N, 1-5
var rpm = 0.0
var gas = 0.0 # 0-1
var kopling = 0.0 # pedal: 0 = dilepas, 1 = diinjak penuh
var direm = false # otomatis tidak naik gigi selagi direm
var kopling_otomatis = false # gigi dipilih pemain, koplingnya bekerja sendiri
var refleks = false # sopir menahan kopling sendiri, misalnya sesudah menabrak

var _starter = 0.0
var _dibatasi = false
var _tunda = 0.0


static func torsi_penuh(r):
	for i in range(1, TORSI.size()):
		if r <= TORSI[i][0]:
			var a = TORSI[i - 1]
			var b = TORSI[i]
			return lerp(a[1], b[1], (r - a[0]) / float(b[0] - a[0]))
	return TORSI[-1][1]


func rasio():
	if gigi == 0:
		return 0.0
	return (GIGI[gigi - 1] if gigi > 0 else -GIGI_MUNDUR) * GARDAN


func nyalakan():
	if not hidup and _starter <= 0.0:
		_starter = 0.7
		emit_signal("distarter")


func matikan():
	hidup = false
	_starter = 0.0


# Kembali "" kalau berhasil, atau alasan kenapa gigi tidak mau masuk
func pindah(tujuan, kecepatan):
	tujuan = int(clamp(tujuan, -1, GIGI.size()))
	if tujuan == gigi:
		return ""
	if tujuan != 0 and kopling < 0.6 and not kopling_otomatis:
		return "kopling"
	if tujuan == -1 and kecepatan > 1.5:
		return "mundur"
	if tujuan > 0 and tujuan < gigi and _rpm_roda(kecepatan, tujuan) > RPM_BATAS:
		return "kencang"
	gigi = tujuan
	if kopling_otomatis:
		_tunda = LAMA_PINDAH
	return ""


# Putaran mesin kalau kopling rapat dan ban tidak selip
func _rpm_roda(kecepatan, g):
	if g == 0:
		return 0.0
	return kecepatan / JARI_BAN * (GIGI[g - 1] if g > 0 else -GIGI_MUNDUR) * GARDAN * KE_RPM


# Hitung satu langkah. kecepatan = laju maju mobil (m/s). Hasilnya gaya dorong roda belakang (N).
func langkah(delta, kecepatan):
	if otomatis:
		_pilih_gigi(kecepatan)
	if otomatis or kopling_otomatis or refleks:
		_atur_kopling(delta, kecepatan)
	_tunda = max(0.0, _tunda - delta)
	var r = rasio()
	var w_roda = kecepatan / JARI_BAN * r
	var cengkeram = 0.0
	if gigi != 0:
		# Yang lebih dulu selip: kopling atau ban. Kalau mobil tertahan tembok, bannya yang berputar
		# di tempat, jadi mesin tidak ikut dipaksa berhenti.
		cengkeram = min(KOPLING_MAKS * pow(1.0 - clamp(kopling, 0.0, 1.0), 1.5), TRAKSI * JARI_BAN / (abs(r) * EFISIENSI))
	var dt = delta / PECAHAN
	var w = rpm / KE_RPM
	var jumlah = 0.0
	if _starter > 0.0:
		_starter -= delta
	for _i in range(PECAHAN):
		var t_mesin = _torsi_mesin(w * KE_RPM)
		var t_kopling = clamp((w - w_roda) * INERSIA / dt + t_mesin, -cengkeram, cengkeram)
		w = max(0.0, w + (t_mesin - t_kopling) / INERSIA * dt)
		jumlah += t_kopling
	rpm = w * KE_RPM
	if hidup and rpm < RPM_MATI and _starter <= 0.0:
		hidup = false
	elif not hidup and rpm > RPM_MATI + 150.0:
		hidup = true # berhasil distarter, atau didorong lalu kopling dilepas
	return jumlah / PECAHAN * r * EFISIENSI / JARI_BAN


func _torsi_mesin(r):
	var gesek = 12.0 + r * 0.005
	if not hidup:
		return 60.0 if _starter > 0.0 else -gesek
	if r > RPM_BATAS:
		_dibatasi = true
	elif r < RPM_BATAS - 200.0:
		_dibatasi = false
	if _dibatasi:
		return -gesek
	var buka = max(0.0 if _tunda > 0.0 else gas, clamp((RPM_LANGSAM + 60.0 - r) / 400.0, 0.0, 0.7))
	return lerp(-gesek, torsi_penuh(r), buka)


func _pilih_gigi(kecepatan):
	if gigi == 0:
		gigi = 1
	if gigi < 0 or _tunda > 0.0:
		return
	var rpm_roda = _rpm_roda(kecepatan, gigi)
	if rpm_roda > lerp(2800.0, 7000.0, gas) and gigi < GIGI.size() and not direm:
		gigi += 1
		_tunda = LAMA_PINDAH
	elif rpm_roda < lerp(1300.0, 3500.0, gas) and gigi > 1:
		gigi -= 1
		_tunda = LAMA_PINDAH


# Diinjak saat pindah gigi dan berhenti, selip saat mulai jalan, rapat begitu putarannya cukup
func _atur_kopling(delta, kecepatan):
	if gigi == 0:
		kopling = 0.0
	elif _tunda > 0.0:
		kopling = 1.0
	elif _rpm_roda(kecepatan, gigi) > 1300.0:
		kopling = move_toward(kopling, 0.0, delta * 6.0)
	elif gas < 0.05:
		kopling = 1.0
	else:
		kopling = 1.0 - clamp((rpm - 1000.0) / 2500.0, 0.0, 1.0)
