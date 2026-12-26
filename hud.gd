extends CanvasLayer

var mobil = null
var sisa_pesan = 0.0
var sudah_jalan = false

onready var meteran = $meteran
onready var sentuh = $sentuh
onready var pesan = $pesan
onready var petunjuk = $petunjuk


func _ready():
	mobil = get_tree().get_nodes_in_group("mobil")[0]
	mobil.connect("pesan", self, "tampilkan")
	meteran.mobil = mobil
	sentuh.mobil = mobil
	pesan.text = ""


func tampilkan(teks):
	pesan.text = teks
	sisa_pesan = 2.5


func _process(delta):
	sisa_pesan -= delta
	pesan.visible = sisa_pesan > 0.0
	sentuh.visible = Pengaturan.sentuh
	meteran.visible = mobil.is_driving
	var layar = sentuh.rect_size
	# Di HP pojok kiri atas, karena bagian bawah dipakai jempol
	if Pengaturan.sentuh:
		meteran.rect_scale = Vector2(0.85, 0.85)
		meteran.rect_position = sentuh.area_aman().position + Vector2(16, 14)
	else:
		meteran.rect_scale = Vector2.ONE
		meteran.rect_position = Vector2(layar.x - 352, layar.y - 312)
	_atur_petunjuk()


# Contekan singkat sampai mobilnya berhasil jalan pertama kali
func _atur_petunjuk():
	if mobil.is_driving and mobil.kmh() > 12.0:
		sudah_jalan = true
	petunjuk.visible = mobil.is_driving and not sudah_jalan
	if not petunjuk.visible:
		return
	if Pengaturan.otomatis:
		petunjuk.text = "Tahan GAS untuk jalan" if Pengaturan.sentuh else "W gas   S rem dan mundur   Spasi rem tangan   C kamera"
	elif Pengaturan.kopling_otomatis:
		petunjuk.text = "Ketuk panah atas untuk gigi 1, lalu tahan GAS" if Pengaturan.sentuh else "Tekan ] untuk gigi 1, lalu tahan W (gas)\n] naik gigi   [ turun gigi   S rem   Spasi rem tangan"
	elif Pengaturan.sentuh:
		petunjuk.text = "Tahan KOPLING, ketuk panah atas untuk gigi 1,\ntahan GAS, lalu lepas KOPLING"
	else:
		petunjuk.text = "Tahan Shift (kopling), tekan ] untuk gigi 1,\ntahan W (gas), lalu lepas Shift"
