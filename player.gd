extends KinematicBody

const WALK_SPEED = 30.0
const RUN_SPEED = 50.0
const JUMP_VELOCITY = 20.0
const GRAVITY = 50.0

var velocity = Vector3.ZERO 
onready var posisi_awal = translation

func _ready() -> void:
	add_to_group("player")

func _physics_process(delta: float) -> void:
	if translation.y < -30.0: # jatuh keluar kota
		translation = posisi_awal
		velocity = Vector3.ZERO
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.1

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var current_speed = WALK_SPEED
	if Input.is_action_pressed("run"):
		current_speed = RUN_SPEED

	# Bukan Input.get_vector(): di 3.5 fungsi itu tidak membaca tombol sentuh dari Input.action_press()
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward"))
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	velocity = move_and_slide(velocity, Vector3.UP, false, 4, 0.785398, false)
