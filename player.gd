extends KinematicBody

# 1 meter = 2,66 unit
const WALK_SPEED = 6.0 # 8 km/jam, jalan cepat
const RUN_SPEED = 14.0 # 19 km/jam, lari
const PERCEPATAN = 45.0
const JUMP_VELOCITY = 10.0
const GRAVITY = 26.0
const TINGGI_LANGKAH = 1.1 # trotoar bisa dinaiki tanpa lompat

var velocity = Vector3.ZERO
var kamera_luar = Camera.new()
var dari_luar = false
var sisa_naik = 0.0

onready var posisi_awal = translation
onready var tinggi_kepala = $head.translation.y


func _ready() -> void:
	add_to_group("player")
	kamera_luar.fov = 65.0
	kamera_luar.near = 0.2
	kamera_luar.far = 1900.0
	kamera_luar.set_as_toplevel(true)
	add_child(kamera_luar)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ganti_kamera") and is_physics_processing():
		dari_luar = not dari_luar
		pakai_kamera()


func pakai_kamera() -> void:
	if dari_luar:
		kamera_luar.global_transform = _tujuan_kamera()
		kamera_luar.current = true
	else:
		$head/Camera.current = true


func _tujuan_kamera() -> Transform:
	var kepala: Transform = $head.global_transform
	var pusat: Vector3 = global_transform.origin + Vector3.UP * (tinggi_kepala - sisa_naik)
	var tujuan: Vector3 = pusat + kepala.basis.z * 8.5 + kepala.basis.x * 1.3 + Vector3.UP * 0.5
	var kena = get_world().direct_space_state.intersect_ray(pusat, tujuan, [self])
	if kena:
		tujuan = kena.position + (pusat - tujuan).normalized() * 0.4
	return Transform(kepala.basis, tujuan)


func _process(_delta: float) -> void:
	if kamera_luar.current:
		kamera_luar.global_transform = _tujuan_kamera()


func _physics_process(delta: float) -> void:
	if translation.y < -30.0: # jatuh keluar kota
		translation = posisi_awal
		velocity = Vector3.ZERO
	var di_tanah := is_on_floor()
	velocity.y = -0.5 if di_tanah else velocity.y - GRAVITY * delta
	if Input.is_action_just_pressed("jump") and di_tanah:
		velocity.y = JUMP_VELOCITY

	# Bukan Input.get_vector(): di 3.5 fungsi itu tidak membaca tombol sentuh dari Input.action_press()
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")).limit_length(1.0)
	var cepat: float = RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	var tujuan := transform.basis * Vector3(input_dir.x, 0, input_dir.y) * cepat
	var datar := Vector3(velocity.x, 0, velocity.z).move_toward(tujuan, PERCEPATAN * delta)
	velocity.x = datar.x
	velocity.z = datar.z

	if di_tanah and tujuan != Vector3.ZERO and velocity.y <= 0.0:
		_naik_trotoar(tujuan.normalized())
	velocity = move_and_slide(velocity, Vector3.UP, false, 4, 0.785398, false)

	# Naiknya dihaluskan supaya kamera dan badan tidak meloncat
	sisa_naik = move_toward(sisa_naik, 0.0, delta * (3.0 + sisa_naik * 8.0))
	$head.translation.y = tinggi_kepala - sisa_naik
	$pivot.translation.y = -sisa_naik


func _naik_trotoar(arah: Vector3) -> void:
	var maju := arah * 0.3
	var atas := Vector3.UP * TINGGI_LANGKAH
	if not test_move(global_transform, maju) or test_move(global_transform, atas):
		return
	var di_atas := global_transform
	di_atas.origin += atas
	if test_move(di_atas, maju):
		return # tembok, bukan trotoar
	var sebelum := translation.y
	global_transform.origin += atas + maju
	move_and_collide(-atas)
	sisa_naik += translation.y - sebelum
