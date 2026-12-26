extends Node

# Ganti bahan kota dan mobil dengan cahaya.shader saat game jalan, supaya jauh lebih ringan.
# Di editor bahannya tetap yang asli. Kaca, krom, dan bahan bertekstur tidak diganti.

const SHADER = preload("res://cahaya.shader")

var ganti = {}


func _ready():
	_telusuri(get_parent())


func _telusuri(node):
	if node is MeshInstance and node.mesh and node.material_override == null:
		for i in range(node.mesh.get_surface_count()):
			var asli = node.get_active_material(i)
			if asli is SpatialMaterial and _bisa(asli):
				if not ganti.has(asli):
					ganti[asli] = _buat(asli)
				node.set_surface_material(i, ganti[asli])
	for anak in node.get_children():
		_telusuri(anak)


func _bisa(m):
	return m.roughness >= 0.3 and m.metallic == 0.0 and not m.flags_transparent \
		and not m.flags_unshaded and m.albedo_texture == null


func _buat(m):
	var baru = ShaderMaterial.new()
	baru.shader = SHADER
	baru.set_shader_param("albedo", m.albedo_color)
	baru.set_shader_param("pakai_warna", 1.0 if m.vertex_color_use_as_albedo else 0.0)
	if m.emission_enabled:
		baru.set_shader_param("emisi", m.emission)
		baru.set_shader_param("kuat_emisi", m.emission_energy)
	return baru
