extends Node

# Skor drift: makin miring, makin kencang, dan makin lama, makin besar poinnya.
# Drift berikutnya yang menyambung dalam JEDA detik menaikkan pengali. Nabrak = hangus.

signal selesai(poin, rekor_baru)

const JEDA = 2.5
const KALI_MAKS = 5
const LAMA_SAH = 0.6 # drift sesingkat ini belum dihitung sebagai sambungan

var poin = 0.0
var kali = 1
var sisa = 0.0
var total = 0 # sejak game dibuka
var terbaik = 0
var aktif = false
var lama = 0.0
var sisi = 0.0

onready var mobil = get_tree().get_nodes_in_group("mobil")[0]


func _ready():
	terbaik = Rekor.ambil("drift", 0)
	mobil.connect("nabrak", self, "_nabrak")


func _physics_process(delta):
	if not mobil.is_driving or mobil.terkunci:
		if poin > 0.0:
			_simpan()
		aktif = false
		return
	var v = mobil.linear_velocity.length() / mobil.SKALA
	var selip = mobil._selip()
	var batas = 0.12 if aktif else 0.22
	if v > 5.0 and abs(selip) > batas and mobil.decit > 0.1:
		if not aktif or sign(selip) != sisi:
			aktif = true
			sisi = sign(selip)
			lama = 0.0
		var sebelum = lama
		lama += delta
		# Baru dihitung setelah terbukti drift, bukan cuma ekornya goyang sebentar
		if sebelum < LAMA_SAH and lama >= LAMA_SAH and poin > 0.0:
			kali = int(min(kali + 1, KALI_MAKS))
		if lama >= LAMA_SAH:
			poin += rad2deg(min(abs(selip), 1.0)) * v * delta * 0.75
			sisa = JEDA
			return
	else:
		aktif = false
	if poin > 0.0:
		sisa -= delta
		if sisa <= 0.0:
			_simpan()


func _simpan():
	var hasil = int(poin) * kali
	total += hasil
	var baru = hasil > terbaik
	if baru:
		terbaik = hasil
		Rekor.simpan("drift", hasil)
	_kosongkan()
	emit_signal("selesai", hasil, baru)


func _nabrak(kuat):
	if kuat < 1.5:
		return # cuma menyerempet
	if poin >= 100.0:
		mobil.emit_signal("pesan", "Nabrak, poin drift hangus")
	_kosongkan()


func _kosongkan():
	poin = 0.0
	kali = 1
	sisa = 0.0
