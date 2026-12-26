extends Spatial

var sensitivity = 0.2

func _ready() -> void:
	add_to_group("kamera")

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT and not Pengaturan.sentuh:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			putar_kamera(event.relative)

# Dipanggil mouse dan geseran jari
func putar_kamera(gerak: Vector2) -> void:
	if not is_processing_input(): # sedang di dalam mobil
		return
	var kali: float = sensitivity * Pengaturan.sensitivitas
	get_parent().rotate_y(deg2rad(-gerak.x * kali))
	rotate_x(deg2rad(-gerak.y * kali))
	rotation.x = clamp(rotation.x, deg2rad(-90), deg2rad(90))
