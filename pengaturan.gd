extends Node

# Pengaturan pemain, disimpan di user://pengaturan.cfg

signal berubah

const BERKAS = "user://pengaturan.cfg"
const DAFTAR = ["otomatis", "kopling_otomatis", "suara", "sensitivitas", "layar_penuh", "sentuh", "waktu", "pandang"]

var otomatis = false
var kopling_otomatis = true # khusus manual: false = kopling harus diinjak sendiri
var suara = 0.8
var sensitivitas = 1.0
var layar_penuh = false
var waktu = 0 # 0 = berjalan, 1 = siang, 2 = sore, 3 = malam
var pandang = 1 # jarak pandang: 0 = dekat, 1 = sedang, 2 = jauh
var sentuh = OS.has_feature("mobile")


func _ready():
	pause_mode = PAUSE_MODE_PROCESS
	var berkas = ConfigFile.new()
	if berkas.load(BERKAS) == OK:
		for nama in DAFTAR:
			var nilai = berkas.get_value("pengaturan", nama, get(nama))
			if typeof(nilai) == typeof(get(nama)):
				set(nama, nilai)
	_terapkan()


func ubah(nama, nilai):
	set(nama, nilai)
	_terapkan()
	var berkas = ConfigFile.new()
	for n in DAFTAR:
		berkas.set_value("pengaturan", n, get(n))
	if berkas.save(BERKAS) != OK:
		push_warning("Pengaturan tidak bisa disimpan")
	emit_signal("berubah")


func _terapkan():
	AudioServer.set_bus_volume_db(0, linear2db(max(suara, 0.0001)))
	AudioServer.set_bus_mute(0, suara <= 0.0)
	if not OS.has_feature("mobile") and OS.window_fullscreen != layar_penuh:
		OS.window_fullscreen = layar_penuh
