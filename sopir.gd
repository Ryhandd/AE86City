extends Spatial

# Sopir yang duduk di AE86. Memakai karakter pemain; posenya dihitung di sini, bukan dari animasi,
# supaya tangannya ikut memutar setir.

const MODEL = preload("res://pembalap 1.glb")
const BESAR = 0.86
const PINGGUL = Vector3(-0.95, 0.06, -0.72) # di mobil, x minus = kanan (setir kanan)
const REBAH = 0.1 # punggung condong ke belakang
const PUSAT_SETIR = Vector3(-0.95, 1.06, 0.6)
const JARI_SETIR = 0.36

var ae86 = null
var rangka = null
var setir_lalu = INF
var dasar = {} # nama tulang: Transform global saat istirahat


func _ready():
	var model = MODEL.instance()
	add_child(model)
	model.get_node("AnimationPlayer").queue_free()
	rangka = model.find_node("Skeleton", true, false)
	var kepala = model.find_node("kepala", true, false)
	kepala.layers = 2 # tidak terlihat dari kamera kabin, karena kameranya di posisi kepala
	for i in range(rangka.get_bone_count()):
		var t = rangka.get_bone_rest(i)
		var induk = rangka.get_bone_parent(i)
		dasar[i] = dasar[induk] * t if induk >= 0 else t
	# Rangka menghadap +Z seperti mobilnya, modelnya yang diputar 180 derajat
	model.rotation.y = PI
	model.scale = Vector3.ONE * BESAR
	var pinggul = dasar[_tulang("pinggul")].origin
	model.translation = PINGGUL - Vector3(pinggul.x, pinggul.y, pinggul.z) * BESAR
	_duduk()


func _process(_delta):
	visible = ae86.is_driving
	if visible and abs(ae86.steering - setir_lalu) > 0.004:
		setir_lalu = ae86.steering
		_pegang_setir()


func _tulang(nama):
	return rangka.find_bone(nama)


# Letak di mobil ke ruang rangka
func _ke_rangka(p):
	return dasar[_tulang("pinggul")].origin + (p - PINGGUL) / BESAR


# Arahkan tulang ke "arah" (ruang rangka) dengan putaran terpendek dari pose istirahatnya
func _arahkan(nama, arah):
	var i = _tulang(nama)
	var b = dasar[i].basis.orthonormalized()
	var dari = b.y
	arah = arah.normalized()
	var sumbu = dari.cross(arah)
	if sumbu.length() > 0.0001:
		b = Basis(sumbu.normalized(), dari.angle_to(arah)) * b
	_pasang(i, b)


func _pasang(i, b):
	var induk = rangka.get_bone_parent(i)
	var asal = (rangka.get_bone_global_pose(induk) * rangka.get_bone_rest(i)) if induk >= 0 else rangka.get_bone_rest(i)
	rangka.set_bone_pose(i, Transform(asal.basis.inverse() * b, Vector3()))


func _duduk():
	var rebah = Basis(Vector3.RIGHT, -REBAH)
	_pasang(_tulang("pinggul"), rebah * dasar[_tulang("pinggul")].basis)
	_pasang(_tulang("kepala"), dasar[_tulang("kepala")].basis)
	for sisi in ["l", "r"]:
		var x = 0.2 if sisi == "l" else -0.2
		_tekuk("paha_" + sisi, "betis_" + sisi, "kaki_" + sisi, _ke_rangka(Vector3(-0.95 + x, 0.02, 0.78)), Vector3(0, 1, 0.2))
		_arahkan("kaki_" + sisi, Vector3(0, -0.45, 1))


func _pegang_setir():
	var putar = clamp(setir_lalu * 4.0, -0.9, 0.9)
	var miring = ae86.setir_awal
	for sisi in ["l", "r"]:
		var arah = 1.0 if sisi == "l" else -1.0
		var di_setir = miring * Basis(Vector3.UP, putar) * Vector3(arah * JARI_SETIR, 0, 0.06)
		var tangan = _ke_rangka(PUSAT_SETIR + di_setir - Vector3(0, 0, 0.1))
		_tekuk("lengan_" + sisi, "hasta_" + sisi, "tangan_" + sisi, tangan, Vector3(arah * 0.7, -1, 0))
		_arahkan("tangan_" + sisi, Vector3(-arah * 0.25, 0.35, 1))


# Dua tulang (lengan atas dan bawah, atau paha dan betis) sampai ujungnya menyentuh "tuju"
func _tekuk(atas, bawah, ujung, tuju, arah_siku):
	var a = _tulang(atas)
	var pangkal = (rangka.get_bone_global_pose(rangka.get_bone_parent(a)) * rangka.get_bone_rest(a)).origin
	var p1 = dasar[a].origin.distance_to(dasar[_tulang(bawah)].origin)
	var p2 = dasar[_tulang(bawah)].origin.distance_to(dasar[_tulang(ujung)].origin)
	var garis = tuju - pangkal
	var jauh = clamp(garis.length(), 0.1, (p1 + p2) * 0.995)
	garis = garis.normalized()
	var ke_siku = (arah_siku - garis * arah_siku.dot(garis)).normalized()
	var x = (jauh * jauh + p1 * p1 - p2 * p2) / (2.0 * jauh)
	var siku = garis * x + ke_siku * sqrt(max(0.0, p1 * p1 - x * x))
	_arahkan(atas, siku)
	_arahkan(bawah, garis * jauh - siku)
