extends Spatial

# Jejak ban di aspal. Tiap ban menggambar pita; pita yang penuh jadi mesh tetap, yang paling lama dibuang.

const LEBAR = 0.25 # setengah lebar tapak
const JARAK = 0.55
const PANJANG_PITA = 30
const WARNA = Color(0.035, 0.035, 0.045)

var pita_maks = 40 if OS.has_feature("mobile") else 90
var bahan = SpatialMaterial.new()
var aktif = {} # nomor ban: {mesh, titik, warna, akhir}


func _ready():
	set_as_toplevel(true)
	global_transform = Transform()
	bahan.flags_unshaded = true
	bahan.flags_transparent = true
	bahan.vertex_color_use_as_albedo = true
	bahan.params_cull_mode = SpatialMaterial.CULL_DISABLED
	bahan.flags_do_not_receive_shadows = true


# p = titik ban menyentuh tanah, kuat = 0 sampai 1
func gores(ban, p, arah_jalan, kuat):
	var a = aktif.get(ban)
	if a == null:
		a = _pita_baru()
		aktif[ban] = a
		kuat *= 0.3 # awal jejaknya pudar
	elif p.distance_to(a.akhir) < JARAK:
		return
	elif p.distance_to(a.akhir) > 6.0: # mobil dipindah
		putus(ban)
		return
	var sisi = arah_jalan.cross(Vector3.UP).normalized() * LEBAR
	_isi(a, p, sisi, kuat)
	if a.titik.size() >= PANJANG_PITA * 2:
		var lanjut = _pita_baru()
		_isi(lanjut, p, sisi, kuat)
		aktif[ban] = lanjut


func putus(ban):
	aktif.erase(ban)


func _pita_baru():
	var m = MeshInstance.new()
	m.mesh = ArrayMesh.new()
	m.material_override = bahan
	m.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	if get_child_count() > pita_maks:
		get_child(0).free()
	return {"mesh": m, "titik": PoolVector3Array(), "warna": PoolColorArray(), "akhir": Vector3()}


func _isi(a, p, sisi, kuat):
	a.akhir = p
	# Pool array di dalam kamus cuma tersalin kalau langsung ditambah, jadi diambil dan ditaruh lagi
	var titik = a.titik
	var warna = a.warna
	var w = Color(WARNA.r, WARNA.g, WARNA.b, kuat * 0.8)
	titik.append(p + sisi)
	titik.append(p - sisi)
	warna.append(w)
	warna.append(w)
	a.titik = titik
	a.warna = warna
	if titik.size() < 4 or not is_instance_valid(a.mesh):
		return
	var isi = []
	isi.resize(Mesh.ARRAY_MAX)
	isi[Mesh.ARRAY_VERTEX] = titik
	isi[Mesh.ARRAY_COLOR] = warna
	if a.mesh.mesh.get_surface_count() > 0:
		a.mesh.mesh.surface_remove(0)
	a.mesh.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, isi)
