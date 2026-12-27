extends Node

# Rekor pemain, disimpan di user://rekor.cfg

const BERKAS = "user://rekor.cfg"

var isi = ConfigFile.new()


func _ready():
	if isi.load(BERKAS) != OK:
		isi = ConfigFile.new() # belum pernah main, atau berkasnya rusak


func ambil(nama, bawaan = null):
	var nilai = isi.get_value("rekor", nama, bawaan)
	return nilai if bawaan == null or typeof(nilai) == typeof(bawaan) else bawaan


func simpan(nama, nilai):
	isi.set_value("rekor", nama, nilai)
	if isi.save(BERKAS) != OK:
		push_warning("Rekor tidak bisa disimpan")


static func waktu(detik):
	return "%d:%05.2f" % [int(detik) / 60, fmod(detik, 60.0)]


static func ribuan(angka):
	var teks = str(int(angka))
	var i = teks.length() - 3
	while i > 0:
		teks = teks.insert(i, ".")
		i -= 3
	return teks
