extends CanvasLayer

# Mode foto dan replay. Keduanya menjeda game, lalu memakai kamera sendiri.
# Replay memutar ulang rekaman beberapa detik terakhir; setelah ditutup semua mobil kembali ke
# tempatnya semula.

const HURUF = preload("res://font/Xolonium-Regular.ttf")
const LAMA_REKAM = 20.0
const JEDA_REKAM = 2 # tiap sekian langkah fisika, jadi 30 kali per detik
const FPS_REKAM = 30.0
const JAUH_FOTO = 160.0 # kamera foto tidak boleh terlalu jauh dari pemain
const LAMA_SUDUT = 4.5 # detik sebelum kamera replay ganti sudut

enum {MATI, FOTO, REPLAY}

var mode = MATI
var dari_menu = false
var kamera = Camera.new()
var kamera_lama = null
var kursor_lama = 0
var bar = null
var tulisan = null
var alas = null
var kilat = null
var rekaman = []
var hitung = 0
var tawaran = 0.0 # sisa detik tombol REPLAY ditampilkan
var pusat = Vector3()
var yaw = 0.0
var pitch = 0.0
var gerak_sentuh = Vector2()
var jari = {}
var tahan = {} # tombol layar yang sedang ditekan
var waktu = 0.0
var lambat = false
var sudut = 0
var sisa_sudut = 0.0
var titik_kamera = Vector3()
var sisa_teks = 0.0
var asli = null

onready var ae86 = get_tree().get_nodes_in_group("mobil")[0]
onready var orang = get_tree().get_nodes_in_group("player")[0]
onready var hud = $"../hud"
onready var menu = $"../menu"
onready var lalin = $"../lalu lintas"
onready var cahaya = $"../cahaya"


func _ready():
	layer = 3
	pause_mode = PAUSE_MODE_PROCESS
	kamera.far = 1900.0
	kamera.near = 0.1
	add_child(kamera)
	tulisan = Label.new()
	tulisan.anchor_right = 1.0
	tulisan.margin_top = 16.0
	tulisan.align = Label.ALIGN_CENTER
	tulisan.add_color_override("font_color_shadow", Color("10161d"))
	add_child(tulisan)
	alas = ColorRect.new()
	alas.color = Color(0.063, 0.086, 0.114, 0.7)
	alas.anchor_top = 1.0
	alas.anchor_right = 1.0
	alas.anchor_bottom = 1.0
	alas.margin_top = -96.0
	alas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(alas)
	bar = HBoxContainer.new()
	bar.anchor_top = 1.0
	bar.anchor_right = 1.0
	bar.anchor_bottom = 1.0
	bar.margin_top = -84.0
	bar.margin_bottom = -20.0
	bar.alignment = BoxContainer.ALIGN_CENTER
	bar.add_constant_override("separation", 10)
	add_child(bar)
	kilat = ColorRect.new()
	kilat.anchor_right = 1.0
	kilat.anchor_bottom = 1.0
	kilat.color = Color(1, 1, 1, 0)
	kilat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kilat)
	_tampil(false)
	$"../skor drift".connect("selesai", self, "_drift_selesai")


func _drift_selesai(poin, _baru):
	if poin >= 800:
		tawaran = 8.0


func _tampil(ya):
	bar.visible = ya
	tulisan.visible = ya


# ---------------------------------------------------------------- merekam

func _physics_process(delta):
	if get_tree().paused:
		return
	tawaran -= delta
	if not ae86.is_driving:
		rekaman.clear()
		return
	hitung += 1
	if hitung % JEDA_REKAM == 0:
		rekaman.append(_potret())
		if rekaman.size() > LAMA_REKAM * FPS_REKAM:
			rekaman.pop_front()


func _roda():
	return [ae86.get_node("VehicleWheel"), ae86.get_node("VehicleWheel2"), ae86.get_node("VehicleWheel3"), ae86.get_node("VehicleWheel4")]


func _potret():
	var roda = []
	for r in _roda():
		roda.append(r.transform)
	var npc = []
	for m in lalin.mobil:
		npc.append(m.global_transform)
	return {"mobil": ae86.global_transform, "roda": roda, "npc": npc, "setir": ae86.steering,
		"decit": ae86.decit, "rpm": ae86.mesin.rpm, "gas": ae86.mesin.gas}


# ---------------------------------------------------------------- buka dan tutup

func buka_foto():
	if mode == REPLAY:
		return
	_buka(FOTO)
	var asal = kamera_lama.global_transform
	kamera.global_transform = asal
	kamera.fov = 65.0
	yaw = asal.basis.get_euler().y
	pitch = asal.basis.get_euler().x
	pusat = ae86.global_transform.origin if ae86.is_driving else orang.global_transform.origin
	if ae86.is_driving and not ae86.kamera_luar.current:
		kamera.global_transform.origin += Vector3.UP * 1.5 - ae86.global_transform.basis.z * 7.0
	_isi_bar([["Jepret", "jepret"], ["Naik", "+naik"], ["Turun", "+turun"], ["Zoom +", "+dekat"], ["Zoom -", "+jauh"], ["Ganti jam", "ganti_jam"], ["Tutup", "tutup"]])
	_tulis("Seret kiri untuk geser, seret kanan untuk menengok" if Pengaturan.sentuh else
		"WASD geser   Q E turun naik   mouse menengok   scroll zoom   T ganti jam\nEnter jepret   Esc selesai", 6.0)


func buka_replay():
	if mode == FOTO:
		return
	if rekaman.size() < FPS_REKAM * 2:
		ae86.emit_signal("pesan", "Nyetir dulu sebentar, baru ada yang diputar ulang")
		if menu.layar.visible:
			menu.mulai()
		return
	_buka(REPLAY)
	asli = _potret()
	asli["laju"] = ae86.linear_velocity
	asli["putar"] = ae86.angular_velocity
	for a in ae86.asap + [ae86.suara_rendah, ae86.suara_tinggi, ae86.suara_decit, ae86.sopir]:
		a.pause_mode = PAUSE_MODE_PROCESS
	waktu = 0.0
	sudut = 0
	lambat = false
	_mulai_sudut()
	_isi_bar([["Ganti kamera", "ganti_sudut"], ["Lambat", "ganti_lambat"], ["Ulangi", "ulangi"], ["Jepret", "jepret"], ["Tutup", "tutup"]])
	_tulis("" if Pengaturan.sentuh else "C ganti kamera   Spasi gerak lambat   R ulangi   Enter jepret   Esc selesai", 5.0)


func _buka(baru):
	mode = baru
	tawaran = 0.0
	dari_menu = menu.layar.visible
	kamera_lama = _kamera_pemain()
	kursor_lama = Input.get_mouse_mode()
	get_tree().paused = true
	menu.layar.visible = false
	hud.visible = false
	ae86.ui_prompt.visible = false
	kamera.current = true
	_tampil(true)
	bar.visible = Pengaturan.sentuh
	if not Pengaturan.sentuh and mode == FOTO:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _kamera_pemain():
	if ae86.is_driving:
		return ae86.kamera_luar if ae86.kamera_luar.current else ae86.get_node("Camera")
	return orang.kamera_luar if orang.dari_luar else orang.get_node("head/Camera")


func tutup():
	if mode == REPLAY:
		_pasang(asli, asli, 0.0)
		ae86.linear_velocity = asli.laju
		ae86.angular_velocity = asli.putar
		for a in ae86.asap + [ae86.suara_rendah, ae86.suara_tinggi, ae86.suara_decit, ae86.sopir]:
			a.pause_mode = PAUSE_MODE_INHERIT
		for a in ae86.asap:
			a.emitting = false
	mode = MATI
	jari.clear()
	tahan.clear()
	gerak_sentuh = Vector2()
	_tampil(false)
	kamera.current = false
	kamera_lama.current = true
	Input.set_mouse_mode(kursor_lama)
	if dari_menu:
		menu.jeda()
	else:
		menu.mulai()


func _isi_bar(daftar):
	for b in bar.get_children():
		b.queue_free()
	for d in daftar:
		var b = Button.new()
		b.text = d[0]
		b.rect_min_size = Vector2(0, 60)
		b.focus_mode = Control.FOCUS_NONE
		if d[1].begins_with("+"):
			b.connect("button_down", self, "_tahan", [d[1].substr(1), true])
			b.connect("button_up", self, "_tahan", [d[1].substr(1), false])
		else:
			b.connect("pressed", self, d[1])
		bar.add_child(b)


func _tahan(nama, ya):
	tahan[nama] = ya


func _tulis(teks, lama):
	tulisan.text = teks
	sisa_teks = lama


# ---------------------------------------------------------------- tombol

func _input(event):
	if mode == MATI:
		if get_tree().paused:
			return
		if event.is_action_pressed("foto"):
			get_tree().set_input_as_handled()
			buka_foto()
		elif event.is_action_pressed("replay"):
			get_tree().set_input_as_handled()
			buka_replay()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("foto" if mode == FOTO else "replay") \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_START):
		tutup()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.scancode:
			KEY_ENTER, KEY_KP_ENTER:
				jepret()
			KEY_T:
				ganti_jam()
			KEY_C:
				ganti_sudut()
			KEY_SPACE:
				ganti_lambat()
			KEY_R:
				ulangi()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_XBOX_A:
				jepret()
			JOY_XBOX_X:
				ganti_lambat()
			JOY_XBOX_Y:
				ganti_sudut()
				ganti_jam()
	elif mode == FOTO and event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_tengok(event.relative * 0.003)
	elif mode == FOTO and event is InputEventMouseButton and event.pressed and not Pengaturan.sentuh:
		if event.button_index == BUTTON_WHEEL_UP:
			kamera.fov = max(15.0, kamera.fov - 4.0)
		elif event.button_index == BUTTON_WHEEL_DOWN:
			kamera.fov = min(100.0, kamera.fov + 4.0)
		elif event.button_index == BUTTON_LEFT:
			jepret()
	elif mode == FOTO and event is InputEventScreenTouch:
		if event.pressed and event.position.y < bar.rect_global_position.y:
			jari[event.index] = "geser" if event.position.x < bar.rect_size.x * 0.4 else "tengok"
		else:
			if jari.get(event.index) == "geser":
				gerak_sentuh = Vector2()
			jari.erase(event.index)
	elif mode == FOTO and event is InputEventScreenDrag and jari.has(event.index):
		if jari[event.index] == "tengok":
			_tengok(event.relative * 0.004)
		else:
			gerak_sentuh = (gerak_sentuh + event.relative / 90.0).limit_length(1.0)
	if not event is InputEventMouse and not event is InputEventScreenTouch:
		get_tree().set_input_as_handled()


func _tengok(gerak):
	var pelan = kamera.fov / 65.0 * Pengaturan.sensitivitas
	yaw -= gerak.x * pelan
	pitch = clamp(pitch - gerak.y * pelan, -1.45, 1.45)


func _process(delta):
	sisa_teks -= delta
	tulisan.visible = mode != MATI and sisa_teks > 0.0
	alas.visible = bar.visible
	kilat.color.a = max(0.0, kilat.color.a - delta * 3.0)
	kilat.visible = kilat.color.a > 0.0 # lapisan transparan selebar layar tetap membebani GPU
	match mode:
		FOTO:
			_gerak_foto(delta)
		REPLAY:
			_putar(delta)


# ---------------------------------------------------------------- foto

func _tombol(scancode):
	return 1.0 if Input.is_key_pressed(scancode) else 0.0


func _gerak_foto(delta):
	var stik = Vector2(Input.get_joy_axis(0, JOY_AXIS_0), Input.get_joy_axis(0, JOY_AXIS_1))
	var lihat = Vector2(Input.get_joy_axis(0, JOY_AXIS_2), Input.get_joy_axis(0, JOY_AXIS_3))
	if lihat.length() > 0.12:
		_tengok(lihat * delta * 2.0)
	if stik.length() < 0.12:
		stik = Vector2()
	var x = _tombol(KEY_D) - _tombol(KEY_A) + stik.x + gerak_sentuh.x
	var z = _tombol(KEY_S) - _tombol(KEY_W) + stik.y + gerak_sentuh.y
	var y = _tombol(KEY_E) - _tombol(KEY_Q) + float(tahan.get("naik", false)) - float(tahan.get("turun", false)) \
		+ Input.get_joy_axis(0, JOY_ANALOG_R2) - Input.get_joy_axis(0, JOY_ANALOG_L2)
	kamera.fov = clamp(kamera.fov + (float(tahan.get("jauh", false)) - float(tahan.get("dekat", false))) * 40.0 * delta, 15.0, 100.0)
	var b = Basis(Vector3(pitch, yaw, 0))
	var laju = 45.0 if Input.is_key_pressed(KEY_SHIFT) else 16.0
	var p = kamera.global_transform.origin + (b.x * x + b.z * z + Vector3.UP * y) * laju * delta
	p = pusat + (p - pusat).limit_length(JAUH_FOTO)
	p.y = max(p.y, 1.0)
	kamera.global_transform = Transform(b, p)


func ganti_jam():
	if mode == FOTO:
		cahaya.atur_jam(cahaya.jam + 1.0)
		_tulis("Jam %02d:%02d" % [int(cahaya.jam), int(fmod(cahaya.jam, 1.0) * 60.0)], 1.5)


func jepret():
	var bar_tampil = bar.visible
	_tampil(false)
	kilat.color.a = 0.0
	sisa_teks = 0.0
	yield(VisualServer, "frame_post_draw")
	yield(VisualServer, "frame_post_draw")
	var gambar = get_viewport().get_texture().get_data()
	gambar.flip_y()
	var t = OS.get_datetime()
	var nama = "AE86 City %d-%02d-%02d %02d.%02d.%02d.png" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	var letak = _simpan(gambar, nama)
	bar.visible = bar_tampil and mode != MATI
	kilat.color.a = 0.7
	if letak == "":
		_tulis("Tidak bisa menyimpan ke galeri. Pakai tangkapan layar HP saja", 4.0)
		bar.visible = false # biar langsung bisa ditangkap layarnya
		yield(get_tree().create_timer(4.0), "timeout")
		bar.visible = bar_tampil and mode != MATI
	else:
		_tulis("Tersimpan di " + letak, 3.0)


func _simpan(gambar, nama):
	# Android baru menolak folder Pictures tanpa izin penyimpanan, tapi Download dan Documents boleh
	for jenis in [OS.SYSTEM_DIR_PICTURES, OS.SYSTEM_DIR_DOWNLOADS, OS.SYSTEM_DIR_DOCUMENTS]:
		var induk = OS.get_system_dir(jenis)
		if induk == "":
			continue
		var letak = induk.plus_file("AE86 City")
		if Directory.new().make_dir_recursive(letak) == OK and gambar.save_png(letak.plus_file(nama)) == OK:
			return letak
	return ""


# ---------------------------------------------------------------- replay

func ganti_sudut():
	if mode == REPLAY:
		sudut = (sudut + 1) % 4
		_mulai_sudut()


func ganti_lambat():
	if mode == REPLAY:
		lambat = not lambat


func ulangi():
	if mode == REPLAY:
		waktu = 0.0
		_mulai_sudut()


func _putar(delta):
	var cepat = 0.35 if lambat else 1.0
	waktu += delta * cepat
	var panjang = (rekaman.size() - 1) / FPS_REKAM
	if waktu >= panjang:
		waktu = 0.0
		_mulai_sudut()
	var n = int(min(waktu * FPS_REKAM, rekaman.size() - 2))
	_pasang(rekaman[n], rekaman[n + 1], waktu * FPS_REKAM - n)
	for a in ae86.asap:
		a.emitting = ae86.decit > 0.3
		a.speed_scale = cepat
	ae86._atur_suara()
	sisa_sudut -= delta * cepat
	if sisa_sudut <= 0.0:
		sudut = (sudut + 1) % 4
		_mulai_sudut()
	_atur_kamera()


func _pasang(a, b, t):
	ae86.global_transform = a.mobil.interpolate_with(b.mobil, t)
	var roda = _roda()
	for i in range(4):
		roda[i].transform = a.roda[i].interpolate_with(b.roda[i], t)
	var geser_setir = lerp(a.setir, b.setir, t)
	ae86.steering = geser_setir
	ae86.setir_pivot.transform.basis = ae86.setir_awal * Basis(Vector3.UP, geser_setir * 4.0)
	ae86.decit = lerp(a.decit, b.decit, t)
	ae86.mesin.rpm = lerp(a.rpm, b.rpm, t)
	ae86.mesin.gas = lerp(a.gas, b.gas, t)
	for i in range(lalin.mobil.size()):
		# NPC yang dipindah mendadak jangan terlihat meluncur
		var jauh = a.npc[i].origin.distance_squared_to(b.npc[i].origin) > 25.0
		lalin.mobil[i].global_transform = a.npc[i] if jauh else a.npc[i].interpolate_with(b.npc[i], t)


# Kamera pinggir jalan ditaruh di tempat yang akan dilewati mobil
func _mulai_sudut():
	sisa_sudut = LAMA_SUDUT
	var n = int(min((waktu + LAMA_SUDUT * 0.55) * FPS_REKAM, rekaman.size() - 1))
	var t = rekaman[n].mobil
	var sisi = 1.0 if n % 2 == 0 else -1.0
	titik_kamera = _aman(t.origin + Vector3.UP * 2.0, t.origin + t.basis.x * 15.0 * sisi + t.basis.z * 5.0 + Vector3.UP * 2.6)


func _aman(dari, ke_sana):
	var kena = ae86.get_world().direct_space_state.intersect_ray(dari, ke_sana, [ae86])
	return kena.position + (dari - ke_sana).normalized() * 0.8 if kena else ke_sana


func _atur_kamera():
	var t = ae86.global_transform
	var lihat = t.origin + Vector3.UP * 1.0
	var letak = titik_kamera
	kamera.fov = 65.0
	match sudut:
		0: # dari pinggir jalan
			kamera.fov = clamp(1150.0 / max(12.0, titik_kamera.distance_to(lihat)), 22.0, 65.0)
		1: # rendah, dekat roda belakang
			letak = _aman(lihat, t.origin + t.basis.x * 5.2 - t.basis.z * 6.5 + Vector3.UP * 0.4)
			lihat = t.origin + t.basis.z * 2.5 + Vector3.UP * 0.4
		2: # mengitari mobil
			var a = waktu * 0.7
			letak = _aman(lihat, t.origin + Vector3(sin(a) * 13.0, 3.6, cos(a) * 13.0))
		3: # dari depan atas
			letak = _aman(lihat, t.origin + t.basis.z * 14.0 + t.basis.x * 4.0 + Vector3.UP * 7.0)
	kamera.global_transform = Transform(Basis(), letak).looking_at(lihat, Vector3.UP)
