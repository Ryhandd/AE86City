extends Control

# Peta kecil: berputar mengikuti arah mobil. Tombol M (atau ketuk petanya) membuka peta besar.

const Jalur = preload("res://jalur.gd")
const HURUF = preload("res://font/Xolonium-Regular.ttf")
const DASAR = Color("e610161d")
const BLOK = Color("2f4a3f")
const JALAN = Color("7d8a93")
const KREM = Color("f4efe2")
const ORANYE = Color("ff9f1c")
const TAHU = Color("fff3d6")
const MOBIL_LAIN = Color("4fc3f7")
const UKURAN = 190.0
const SKALA_KECIL = 0.34 # piksel per unit
const UKURAN_BESAR = 570.0

var besar = false
var ganjil = false
var huruf = DynamicFont.new()

onready var ae86 = get_tree().get_nodes_in_group("mobil")[0]
onready var orang = get_tree().get_nodes_in_group("player")[0]
onready var acara = get_node("../../acara")
onready var lalin = get_node("../../lalu lintas")
onready var sentuh = get_node("../sentuh")


func _ready():
	huruf.font_data = HURUF
	huruf.size = 17
	huruf.use_filter = true
	rect_clip_content = true


func _gambar_jalan():
	var a = Jalur.letak(Vector2(0, 0))
	var b = Jalur.letak(Vector2(4, 4))
	draw_rect(Rect2(a, b - a), JALAN)
	for i in range(4):
		for j in range(4):
			var p = Jalur.letak(Vector2(i, j)) + Vector2(34, 34)
			draw_rect(Rect2(p, Jalur.letak(Vector2(i + 1, j + 1)) - Vector2(34, 34) - p), BLOK)


func _unhandled_input(event):
	if event.is_action_pressed("peta"):
		besar = not besar


func _gui_input(event):
	if event is InputEventMouseButton and event.pressed:
		besar = not besar
		accept_event()


func _process(_delta):
	ganjil = not ganjil
	if ganjil:
		return
	var layar = sentuh.rect_size
	if besar:
		var u = min(UKURAN_BESAR, layar.y - 130.0)
		rect_size = Vector2(u, u)
		rect_position = Vector2((layar.x - u) / 2.0, layar.y - u - 16.0) # sisakan atasnya untuk waktu balapan
	else:
		rect_size = Vector2(UKURAN, UKURAN)
		# Di HP di sebelah meteran, karena bagian bawah dipakai jempol
		if Pengaturan.sentuh:
			rect_position = sentuh.area_aman().position + Vector2(318 if ae86.is_driving else 16, 14)
		else:
			rect_position = Vector2(24, layar.y - UKURAN - 24)
	update()


func _draw():
	var mobil = _datar(ae86.global_transform.origin)
	var pusat = mobil if ae86.is_driving else _datar(orang.global_transform.origin)
	var hadap = ae86._hadap() if ae86.is_driving else orang.rotation.y + PI
	var kali = SKALA_KECIL
	var putar = hadap - PI # utara di atas saat mobil menghadap utara
	if besar:
		pusat = (Jalur.letak(Vector2(0, 0)) + Jalur.letak(Vector2(4, 4))) / 2.0
		kali = rect_size.x / 1790.0
		putar = 0.0
	var t = Transform2D(putar, rect_size / 2.0) * Transform2D(Vector2(kali, 0), Vector2(0, kali), -pusat * kali)
	draw_rect(Rect2(Vector2(), rect_size), DASAR)
	draw_set_transform_matrix(t)
	_gambar_jalan()
	draw_set_transform_matrix(Transform2D())

	if acara.rute_peta.size() > 1:
		var garis = PoolVector2Array()
		for p in acara.rute_peta:
			garis.append(t.xform(p))
		draw_polyline(garis, ORANYE, 5.0 if besar else 4.0)
	for m in lalin.mobil:
		_mobil(t.xform(m.tengah), m.arah.angle() + putar, 5.5, MOBIL_LAIN)
	if acara.keadaan == acara.SANTAI:
		for i in range(acara.awal.size()):
			var p = _di_dalam(t.xform(_datar(acara.awal[i].origin)))
			var warna = TAHU if i == acara.TAHU else ORANYE
			draw_circle(p, 6.0, DASAR)
			draw_circle(p, 4.5, warna)
			if besar:
				draw_string(huruf, p + Vector2(11, 6), acara.nama_acara(i), KREM)
	elif acara.tujuan != null:
		var p = _di_dalam(t.xform(acara.tujuan))
		draw_circle(p, 8.0, DASAR)
		draw_circle(p, 6.0, TAHU if acara.keadaan == acara.ANTAR else ORANYE)
	if not ae86.is_driving:
		draw_circle(t.xform(mobil), 5.0, KREM)
	_mobil(t.xform(mobil if ae86.is_driving else pusat), -hadap + PI / 2.0 + putar, 8.0, Color.white)
	if not besar:
		var u = _di_dalam(rect_size / 2.0 + Vector2.UP.rotated(putar) * 500.0)
		draw_string(huruf, u + Vector2(-6, 6), "U", KREM)
	draw_rect(Rect2(Vector2.ONE, rect_size - Vector2(2, 2)), Color(KREM.r, KREM.g, KREM.b, 0.5), false, 2.0)


func _datar(p):
	return Vector2(p.x, p.z)


# Yang di luar peta ditempel di tepinya supaya arahnya tetap kelihatan
func _di_dalam(p):
	return Vector2(clamp(p.x, 12, rect_size.x - 12), clamp(p.y, 12, rect_size.y - 12))


func _mobil(p, sudut, besarnya, warna):
	var u = Vector2(cos(sudut), sin(sudut)) * besarnya
	var v = u.tangent() * 0.62
	draw_colored_polygon(PoolVector2Array([p + u * 1.2, p - u + v, p - u * 0.5, p - u - v]), warna)
