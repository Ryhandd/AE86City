extends Spatial
# Animasi otomatis: diam, jalan, lari, lompat. Dipilih dari kecepatan gerak induknya,
# jadi script pemain tidak perlu diubah. Depan karakter = -Z.

export var mulai_lari := 10.0 # di atas kecepatan ini memakai animasi lari
export var kepala_layer_2 := true # kamera orang pertama yang tidak melihat layer 2 tidak terhalang kepala
export var hadap_arah_gerak := true # badan ikut serong saat jalan menyamping

# Kecepatan asli tiap animasi (unit per detik) supaya telapak kaki tidak meluncur
const LAJU_JALAN = 3.12
const LAJU_LARI = 13.16

var laju := 0.0
var lama_di_udara := 0.0
var tubuh: KinematicBody = null
onready var posisi_lama := global_transform.origin
onready var model: Spatial = $model
onready var anim: AnimationPlayer = $model/AnimationPlayer

func _ready() -> void:
	var n = get_parent()
	while n and not n is KinematicBody:
		n = n.get_parent()
	tubuh = n
	if kepala_layer_2:
		model.find_node("kepala", true, false).layers = 2
	anim.play("diam-loop")

func _physics_process(delta: float) -> void:
	var pindah := (global_transform.origin - posisi_lama) / delta
	posisi_lama = global_transform.origin
	pindah.y = 0
	if pindah.length() > 200.0: # dipindah mendadak, bukan berjalan
		pindah = Vector3.ZERO
	laju = lerp(laju, pindah.length(), 0.3)

	var arah := global_transform.basis.xform_inv(pindah)
	var mundur := arah.z > 0.1 and arah.z >= abs(arah.x) * 0.5
	var serong := 0.0
	if hadap_arah_gerak and pindah.length() > 0.5:
		if mundur:
			arah = -arah
		serong = clamp(atan2(-arah.x, -arah.z), -1.0, 1.0)
	model.rotation.y = lerp_angle(model.rotation.y, serong, 0.2)

	if tubuh and not tubuh.is_on_floor():
		lama_di_udara += delta
	else:
		lama_di_udara = 0.0

	if lama_di_udara > 0.12:
		putar("lompat-loop", 1.0)
	elif laju < 0.4:
		putar("diam-loop", 1.0)
	elif laju < mulai_lari:
		putar("jalan-loop", clamp(laju / LAJU_JALAN, 0.6, 2.4) * (-1.0 if mundur else 1.0))
	else:
		putar("lari-loop", clamp(laju / LAJU_LARI, 0.7, 2.2) * (-1.0 if mundur else 1.0))

func putar(nama: String, cepat: float) -> void:
	if anim.assigned_animation != nama:
		anim.play(nama, 0.2)
	anim.playback_speed = cepat
