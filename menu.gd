extends CanvasLayer

# Menu awal, jeda, pengaturan, dan daftar kontrol. Tetap jalan saat game dijeda.

const KONTROL = """JALAN KAKI
W A S D  jalan     Shift  lari     Spasi  lompat
E  masuk mobil     C  ganti kamera

MOBIL
W  gas     S  rem     A D  setir     Spasi  rem tangan
E  turun     C  ganti kamera     T  balikkan mobil
Drift: sambil kencang, belok lalu ketuk Spasi, tahan gas.

GIGI MANUAL
]  naik gigi     [  turun gigi     (urutannya R N 1 2 3 4 5)
1 sampai 5  langsung pilih gigi     N  netral     R  mundur

KALAU KOPLING INJAK SENDIRI
Shift atau Q  kopling (tahan)     F  starter kalau mesin mati
Tahan kopling, masukkan gigi 1, injak gas, lepas kopling."""

const KONTROL_SENTUH = """JALAN KAKI
Jempol kiri untuk jalan, geser sisi kanan untuk menengok.
Tombol MASUK muncul kalau dekat mobil.

MOBIL
Panah kiri kanan untuk setir, GAS dan REM di kanan.
TURUN, BALIK (balikkan mobil), dan KAM (kamera) ada di atas.
Drift: sambil kencang, belok lalu ketuk REM TANGAN, tahan GAS.

GIGI MANUAL
Panah atas naik gigi, panah bawah turun gigi (R N 1 2 3 4 5).

KALAU KOPLING INJAK SENDIRI
Tahan KOPLING, ketuk panah atas, tahan GAS, lepas KOPLING.
START muncul kalau mesin mati."""

var sudah_mulai = false
var sudut = 0.6

onready var kamera = $kamera
onready var layar = $layar
onready var halaman = {"utama": $layar/utama, "pengaturan": $layar/pengaturan, "kontrol": $layar/kontrol}
onready var utama = $layar/utama
onready var atur = $layar/pengaturan
onready var mobil = get_tree().get_nodes_in_group("mobil")[0]
onready var player = get_tree().get_nodes_in_group("player")[0]
onready var hud = $"../hud"


func _ready():
	utama.get_node("main").connect("pressed", self, "mulai")
	utama.get_node("atur").connect("pressed", self, "buka", ["pengaturan"])
	utama.get_node("kontrol").connect("pressed", self, "buka", ["kontrol"])
	utama.get_node("ulang").connect("pressed", self, "ulang")
	utama.get_node("keluar").connect("pressed", self, "keluar")
	for h in ["pengaturan", "kontrol"]:
		halaman[h].get_node("kembali").connect("pressed", self, "buka", ["utama"])

	atur.get_node("transmisi/manual").connect("pressed", Pengaturan, "ubah", ["otomatis", false])
	atur.get_node("transmisi/otomatis").connect("pressed", Pengaturan, "ubah", ["otomatis", true])
	atur.get_node("kopling/injak").connect("pressed", Pengaturan, "ubah", ["kopling_otomatis", false])
	atur.get_node("kopling/otomatis").connect("pressed", Pengaturan, "ubah", ["kopling_otomatis", true])
	atur.get_node("sentuh/mati").connect("pressed", Pengaturan, "ubah", ["sentuh", false])
	atur.get_node("sentuh/nyala").connect("pressed", Pengaturan, "ubah", ["sentuh", true])
	atur.get_node("penuh/mati").connect("pressed", Pengaturan, "ubah", ["layar_penuh", false])
	atur.get_node("penuh/nyala").connect("pressed", Pengaturan, "ubah", ["layar_penuh", true])
	atur.get_node("suara/geser").value = Pengaturan.suara * 100
	atur.get_node("suara/geser").connect("value_changed", self, "_suara")
	atur.get_node("kamera/geser").value = Pengaturan.sensitivitas * 100
	atur.get_node("kamera/geser").connect("value_changed", self, "_kamera")
	atur.get_node("penuh").visible = not OS.has_feature("mobile")
	atur.get_node("sentuh").visible = not OS.has_feature("mobile")
	Pengaturan.connect("berubah", self, "_segarkan")
	_segarkan()

	get_tree().paused = true
	kamera.current = true
	player.visible = false
	_tampil(true)


func _process(delta):
	# Latar menu awal: kamera berputar pelan mengelilingi AE86
	if layar.visible and not sudah_mulai:
		sudut += delta * 0.12
		var pusat = mobil.global_transform.origin
		var posisi = pusat + Vector3(sin(sudut) * 13.0, 3.2, cos(sudut) * 13.0)
		kamera.global_transform = Transform(Basis(), posisi).looking_at(pusat + Vector3.UP * 1.2, Vector3.UP)
		# Geser gambar ke kanan supaya mobil tidak tertutup menu
		kamera.h_offset = -4.2


func _input(event):
	if event.is_action_pressed("ui_cancel"):
		get_tree().set_input_as_handled()
		_mundur()


func _notification(apa):
	match apa:
		MainLoop.NOTIFICATION_WM_GO_BACK_REQUEST: # tombol kembali Android
			_mundur()
		MainLoop.NOTIFICATION_APP_PAUSED:
			if sudah_mulai and not layar.visible:
				jeda()


func _mundur():
	if not layar.visible:
		jeda()
	elif not utama.visible:
		buka("utama")
	elif sudah_mulai:
		mulai()


func mulai():
	if not sudah_mulai:
		sudah_mulai = true
		player.visible = true
		player.pakai_kamera()
	_tampil(false)
	get_tree().paused = false


func jeda():
	get_tree().paused = true
	_tampil(true)


func _tampil(ya):
	layar.visible = ya
	hud.visible = not ya
	if ya:
		buka("utama")
		utama.get_node("judul").text = "Jeda" if sudah_mulai else "AE86 City"
		utama.get_node("main").text = "Lanjut" if sudah_mulai else "Main"
		utama.get_node("ulang").visible = sudah_mulai
	if ya or Pengaturan.sentuh:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func buka(nama):
	for h in halaman:
		halaman[h].visible = h == nama
	$layar/gelap.margin_right = {"utama": 560, "pengaturan": 830, "kontrol": 940}[nama]
	if nama == "kontrol":
		halaman.kontrol.get_node("isi").text = KONTROL_SENTUH if Pengaturan.sentuh else KONTROL
	halaman[nama].get_node("main" if nama == "utama" else "kembali").grab_focus()


func ulang():
	get_tree().paused = false
	get_tree().reload_current_scene()


func keluar():
	get_tree().quit()


func _suara(nilai):
	Pengaturan.ubah("suara", nilai / 100.0)
	if not $contoh_suara.playing:
		$contoh_suara.play()


func _kamera(nilai):
	Pengaturan.ubah("sensitivitas", nilai / 100.0)


func _segarkan():
	atur.get_node("transmisi/manual").pressed = not Pengaturan.otomatis
	atur.get_node("transmisi/otomatis").pressed = Pengaturan.otomatis
	# Kopling hanya berlaku untuk manual
	atur.get_node("kopling").modulate.a = 0.3 if Pengaturan.otomatis else 1.0
	atur.get_node("kopling/injak").disabled = Pengaturan.otomatis
	atur.get_node("kopling/otomatis").disabled = Pengaturan.otomatis
	atur.get_node("kopling/injak").pressed = not Pengaturan.kopling_otomatis
	atur.get_node("kopling/otomatis").pressed = Pengaturan.kopling_otomatis
	atur.get_node("sentuh/mati").pressed = not Pengaturan.sentuh
	atur.get_node("sentuh/nyala").pressed = Pengaturan.sentuh
	atur.get_node("penuh/mati").pressed = not Pengaturan.layar_penuh
	atur.get_node("penuh/nyala").pressed = Pengaturan.layar_penuh
	atur.get_node("suara/angka").text = str(int(round(Pengaturan.suara * 100)))
	atur.get_node("kamera/angka").text = str(int(round(Pengaturan.sensitivitas * 100)))
