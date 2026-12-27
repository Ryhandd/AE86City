extends Node

# Stik gamepad (tata letak Xbox). Beberapa tombol artinya beda saat jalan kaki dan saat menyetir,
# jadi tombol stik dipasang ulang tiap kali naik atau turun mobil.

const DI_MOBIL = {
	"move_forward": ["sumbu", JOY_ANALOG_R2, 1], "move_backward": ["sumbu", JOY_ANALOG_L2, 1],
	"rem_tangan": ["tombol", JOY_XBOX_A], "kopling": ["tombol", JOY_XBOX_B],
	"gigi_naik": ["tombol", JOY_R], "gigi_turun": ["tombol", JOY_L],
	"reset_mobil": ["tombol", JOY_DPAD_UP], "starter": ["tombol", JOY_DPAD_DOWN]
}
const JALAN_KAKI = {
	"move_forward": ["sumbu", JOY_AXIS_1, -1], "move_backward": ["sumbu", JOY_AXIS_1, 1],
	"jump": ["tombol", JOY_XBOX_A], "run": ["tombol", JOY_R]
}
const SELALU = {
	"move_left": ["sumbu", JOY_AXIS_0, -1], "move_right": ["sumbu", JOY_AXIS_0, 1],
	"interact": ["tombol", JOY_XBOX_X], "ganti_kamera": ["tombol", JOY_XBOX_Y],
	"mulai_acara": ["tombol", JOY_DPAD_RIGHT], "peta": ["tombol", JOY_SELECT]
}
const MATI = 0.12 # stik yang sedikit miring dianggap diam
const LAJU_KAMERA = 900.0

var menyetir = null
var mobil = null


func _process(delta):
	if mobil == null or not is_instance_valid(mobil):
		var semua = get_tree().get_nodes_in_group("mobil")
		if semua.empty():
			return
		mobil = semua[0]
		mobil.connect("nabrak", self, "_getar")
	if mobil.is_driving != menyetir:
		menyetir = mobil.is_driving
		_pasang()
	for alat in Input.get_connected_joypads():
		var gerak = Vector2(Input.get_joy_axis(alat, JOY_AXIS_2), Input.get_joy_axis(alat, JOY_AXIS_3))
		if gerak.length() > MATI:
			get_tree().call_group("kamera", "putar_kamera", gerak * gerak.length() * LAJU_KAMERA * delta)


func _pasang():
	for daftar in [DI_MOBIL, JALAN_KAKI, SELALU]:
		for aksi in daftar:
			for e in InputMap.get_action_list(aksi):
				if e is InputEventJoypadButton or e is InputEventJoypadMotion:
					InputMap.action_erase_event(aksi, e)
			Input.action_release(aksi)
	for daftar in [DI_MOBIL if menyetir else JALAN_KAKI, SELALU]:
		for aksi in daftar:
			var isi = daftar[aksi]
			var e = null
			if isi[0] == "sumbu":
				e = InputEventJoypadMotion.new()
				e.axis = isi[1]
				e.axis_value = isi[2]
				InputMap.action_set_deadzone(aksi, MATI)
			else:
				e = InputEventJoypadButton.new()
				e.button_index = isi[1]
			e.device = -1 # stik mana pun
			InputMap.action_add_event(aksi, e)


func _getar(kuat):
	for alat in Input.get_connected_joypads():
		Input.start_joy_vibration(alat, 0.2, clamp(kuat / 8.0, 0.2, 1.0), 0.25)
