tool
extends EditorScenePostImport

# Dijalankan Godot tiap kali "town 1.glb" diimpor, jadi aset kota bisa diganti tanpa merakit apa pun.
# - Bahan satu mesh disatukan jadi satu permukaan berwarna per titik (kaca gedung tetap sendiri).
# - Pohon, lampu, dan taman dipotong per petak supaya yang tidak terlihat tidak ikut digambar.
# - Collision dibuat dari bentuk aslinya.
# - Letak lampu jalan dicatat di meta "lampu" untuk cahaya malam.

const HIASAN = ["Kota_Pohon", "Kota_Lampu", "Kota_Taman"]
const TERPISAH = ["Kaca Gedung", "Kaca Gedung Tua", "Air", "Lampu Merah", "Lampu Kuning", "Lampu Hijau"]
const PETAK = 215.8

var akar = null
var bahan = null


func post_import(scene):
	akar = scene
	bahan = load("res://kota.tres")
	var petak = {}
	for node in scene.get_children():
		if not node is MeshInstance or node.mesh == null:
			continue
		if node.name == "Kota_Lampu":
			scene.set_meta("lampu", _letak_lampu(node.mesh))
		if node.name in HIASAN:
			_potong(node, petak)
			scene.remove_child(node)
			node.free()
			continue
		if node.name != "Kota_Marka":
			_beri_collision(node, node.mesh.get_faces())
		node.mesh = _satukan(node.mesh)
	for kunci in petak:
		var m = MeshInstance.new()
		m.name = "Hiasan_%d_%d" % [kunci.x, kunci.y]
		m.mesh = _jadi_mesh([petak[kunci]], [bahan])
		scene.add_child(m)
		m.owner = scene
		_beri_collision(m, petak[kunci].titik)
	return scene


func _wadah():
	return {"titik": PoolVector3Array(), "arah": PoolVector3Array(), "warna": PoolColorArray()}


# Kode di alpha warna, dibaca cahaya.shader: 0.95 = dinding (warnanya beda tiap kota), 0.1 = selalu menyala
func _warna(m):
	var c = m.albedo_color
	c.a = 1.0
	if m.resource_name.begins_with("Dinding") or m.resource_name.begins_with("Aksen"):
		c.a = 0.95
	elif m.emission_enabled:
		c.a = 0.1
	return c


func _satukan(mesh):
	var utama = _wadah()
	var isi = []
	var semua_bahan = []
	for i in range(mesh.get_surface_count()):
		var m = mesh.surface_get_material(i)
		var data = mesh.surface_get_arrays(i)
		if m.resource_name in TERPISAH:
			var w = _wadah()
			_tambah(w, data, Color.white)
			isi.append(w)
			semua_bahan.append(m)
		else:
			_tambah(utama, data, _warna(m))
	if utama.titik.size() > 0:
		isi.push_front(utama)
		semua_bahan.push_front(bahan)
	return _jadi_mesh(isi, semua_bahan)


func _tambah(w, data, warna):
	var titik = w.titik
	var arah = w.arah
	var c = w.warna
	for n in data[Mesh.ARRAY_INDEX]:
		titik.append(data[Mesh.ARRAY_VERTEX][n])
		arah.append(data[Mesh.ARRAY_NORMAL][n])
		c.append(warna)
	w.titik = titik
	w.arah = arah
	w.warna = c


func _potong(node, petak):
	for i in range(node.mesh.get_surface_count()):
		var data = node.mesh.surface_get_arrays(i)
		var warna = _warna(node.mesh.surface_get_material(i))
		var v = data[Mesh.ARRAY_VERTEX]
		var a = data[Mesh.ARRAY_NORMAL]
		var n = data[Mesh.ARRAY_INDEX]
		var ember = {}
		for t in range(0, n.size(), 3):
			var p = (v[n[t]] + v[n[t + 1]] + v[n[t + 2]]) / 3.0
			var kunci = Vector2(floor(p.x / PETAK), floor(p.z / PETAK))
			if not ember.has(kunci):
				ember[kunci] = []
			ember[kunci].append(t)
		for kunci in ember:
			if not petak.has(kunci):
				petak[kunci] = _wadah()
			var w = petak[kunci]
			var titik = w.titik
			var arah = w.arah
			var c = w.warna
			for t in ember[kunci]:
				for k in range(3):
					titik.append(v[n[t + k]])
					arah.append(a[n[t + k]])
					c.append(warna)
			w.titik = titik
			w.arah = arah
			w.warna = c


func _jadi_mesh(isi, semua_bahan):
	var hasil = ArrayMesh.new()
	for i in range(isi.size()):
		var alat = SurfaceTool.new()
		alat.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(isi[i].titik.size()):
			alat.add_normal(isi[i].arah[k])
			alat.add_color(isi[i].warna[k])
			alat.add_vertex(isi[i].titik[k])
		alat.index()
		alat.commit(hasil)
		hasil.surface_set_material(i, semua_bahan[i])
	return hasil


func _beri_collision(node, segitiga):
	var badan = StaticBody.new()
	badan.name = "StaticBody"
	node.add_child(badan)
	badan.owner = akar
	var bentuk = CollisionShape.new()
	bentuk.name = "CollisionShape"
	bentuk.shape = ConcavePolygonShape.new()
	bentuk.shape.set_faces(segitiga)
	badan.add_child(bentuk)
	bentuk.owner = akar


# Tiap kepala lampu adalah kotak 12 segitiga
func _letak_lampu(mesh):
	var hasil = PoolVector3Array()
	for i in range(mesh.get_surface_count()):
		if mesh.surface_get_material(i).resource_name != "Cahaya Lampu":
			continue
		var data = mesh.surface_get_arrays(i)
		var n = data[Mesh.ARRAY_INDEX]
		for t in range(0, n.size() - 35, 36):
			var p = Vector3()
			for k in range(36):
				p += data[Mesh.ARRAY_VERTEX][n[t + k]]
			hasil.append(p / 36.0)
	return hasil
