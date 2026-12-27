tool
extends EditorScenePostImport

# Dijalankan Godot tiap kali "car npc N.glb" diimpor. Semua bahan tiap bagian mobil disatukan jadi
# satu permukaan berwarna per titik, supaya belasan mobil tetap ringan di HP.
# Alpha warna dipakai sebagai kode lampu dan dibaca cahaya.shader.

const KODE = {"Lampu Rem": 0.8, "Lampu Sein": 0.6, "Lampu Depan": 0.2} # sein kanan = 0.4


func post_import(scene):
	_telusuri(scene)
	return scene


func _telusuri(node):
	if node is MeshInstance and node.mesh:
		node.mesh = _satukan(node.mesh)
	for anak in node.get_children():
		_telusuri(anak)


func _satukan(mesh):
	var titik = PoolVector3Array()
	var arah = PoolVector3Array()
	var warna = PoolColorArray()
	var urutan = PoolIntArray()
	for i in range(mesh.get_surface_count()):
		var isi = mesh.surface_get_arrays(i)
		var bahan = mesh.surface_get_material(i)
		var kode = KODE.get(bahan.resource_name, 1.0)
		var awal = titik.size()
		for v in isi[Mesh.ARRAY_VERTEX]:
			var c = bahan.albedo_color
			# Sisi kiri mobil ada di +X
			c.a = 0.4 if kode == 0.6 and v.x < 0.0 else kode
			warna.append(c)
		titik.append_array(isi[Mesh.ARRAY_VERTEX])
		arah.append_array(isi[Mesh.ARRAY_NORMAL])
		for n in isi[Mesh.ARRAY_INDEX]:
			urutan.append(awal + n)
	var gabung = []
	gabung.resize(Mesh.ARRAY_MAX)
	gabung[Mesh.ARRAY_VERTEX] = titik
	gabung[Mesh.ARRAY_NORMAL] = arah
	gabung[Mesh.ARRAY_COLOR] = warna
	gabung[Mesh.ARRAY_INDEX] = urutan
	var hasil = ArrayMesh.new()
	hasil.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, gabung)
	return hasil
