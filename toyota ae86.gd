extends VehicleBody

signal pesan(teks)
signal nabrak(kuat) # perubahan laju mendadak saat bersentuhan, dalam meter per detik

const Mesin = preload("res://mesin 4a-ge.gd")
const Sopir = preload("res://sopir.gd")
const BekasBan = preload("res://bekas ban.gd")
const SUARA_RENDAH = preload("res://suara/mesin_rendah.wav")
const SUARA_TINGGI = preload("res://suara/mesin_tinggi.wav")
const SUARA_DECIT = preload("res://suara/decit.wav")
const SUARA_STARTER = preload("res://suara/starter.wav")

# AE86 asli panjangnya 4,2 m dan modelnya 11,17 unit, jadi 1 meter = 2,66 unit
const SKALA = 2.66
const MASSA = 1000.0 # kg, mobil dan sopir
const REM_MAKS = 9000.0 # N, keempat roda
const REM_TANGAN = 6000.0 # N, roda belakang, saat pelan
const REM_TANGAN_DRIFT = 2300.0 # N, saat kencang: cukup untuk melepas ekor tanpa mematikan laju
const CENGKERAM_DEPAN = 1.2
const CENGKERAM_BELAKANG = 1.1
const SELIP_DRIFT = 0.42 # rad; sudut nyatanya jadi sekitar 35-45 derajat
const DORONG_DRIFT = 2.8 # m/s2, dorongan ke arah luncur selama gas ditahan
const HAMBATAN_UDARA = 0.43 # N per (m/s)^2
const HAMBATAN_BAN = 150.0 # N
const JARAK_SUMBU = 2.32 # m
const LAJU_KELUAR = 2.8 # m/s, sekitar 10 km/jam
const AKSI_GIGI = {"gigi_r": -1, "gigi_n": 0, "gigi_1": 1, "gigi_2": 2, "gigi_3": 3, "gigi_4": 4, "gigi_5": 5}

export var MAX_STEER_ANGLE = 0.55

var mesin = Mesin.new()
var minta_interaksi = false
var kamera_luar = null
var suara_rendah = null
var suara_tinggi = null
var suara_starter = null
var posisi_awal = Transform()
var lama_diam = 0.0
var sisa_benturan = 0.0
var laju_lalu = 0.0
var drift = 0.0 # 0 = menyetir biasa, 1 = sedang drift
var cengkeram_belakang = CENGKERAM_BELAKANG
var arah_lalu = 0.0
var belok_jalan = 0.0
var bekas_ban = null
var sopir = null
var asap = [] # dua gumpalan di ban belakang
var suara_decit = null
var decit = 0.0 # 0 sampai 1, seberapa keras ban menggeser
var terkunci = false # hitungan mundur balapan: mobil ditahan di tempat
var kecepatan_lalu = Vector3()

# Setir di model baru sudah punya engsel dan kemiringan sendiri
onready var setir_pivot = $"toyota ae86/setir"
onready var setir_awal = setir_pivot.transform.basis

var is_driving = false
var player_karakter = null
var player_near = null
var outline_mesh = null
var ui_prompt = null

# Posisi pintu mobil dalam koordinat lokal (Y disetel 0 karena kita pakai pencarian jarak 2D)
const LEFT_DOOR_LOCAL = Vector3(-2.6, 0.0, -0.8)
const RIGHT_DOOR_LOCAL = Vector3(2.6, 0.0, -0.8)

func _ready():
	# Mode STATIC saat parkir agar mobil kokoh seperti tembok dan tidak bisa didorong/dilontarkan player
	mode = RigidBody.MODE_STATIC
	mass = MASSA
	gravity_scale = SKALA # supaya beratnya sesuai dengan skala dunia
	continuous_cd = true
	contact_monitor = true # untuk tahu sedang menempel di tembok atau mobil lain
	contacts_reported = 4
	posisi_awal = global_transform
	add_to_group("mobil")
	add_to_group("kamera")
	
	# Ubah ukuran area deteksi secara dinamis agar lebih besar dari bodi fisik mobil
	# (Menyelesaikan bug bawaan scene di mana Area deteksi berukuran sama persis dengan bodi fisik)
	var area_collision = get_node_or_null("Area/CollisionShape")
	if area_collision and area_collision.shape is BoxShape:
		area_collision.shape = area_collision.shape.duplicate()
		area_collision.shape.extents = Vector3(6.5, 3.5, 7.5) # Lebar, tinggi, panjang deteksi yang ideal
	
	_pasang_roda()
	
	# Konfigurasi ban agar berkendara realistis (Rear Wheel Drive)
	$VehicleWheel.use_as_steering = true
	$VehicleWheel.use_as_traction = false
	
	$VehicleWheel2.use_as_steering = true
	$VehicleWheel2.use_as_traction = false
	
	$VehicleWheel3.use_as_steering = false
	$VehicleWheel3.use_as_traction = true
	
	$VehicleWheel4.use_as_steering = false
	$VehicleWheel4.use_as_traction = true
	
	# Optimasi parameter suspensi & grip ban
	for wheel in [$VehicleWheel, $VehicleWheel2, $VehicleWheel3, $VehicleWheel4]:
		wheel.suspension_stiffness = 60.0
		wheel.suspension_max_force = 40000.0
		wheel.wheel_rest_length = 0.19
		wheel.damping_compression = 3.5
		wheel.damping_relaxation = 5.0
		wheel.wheel_friction_slip = CENGKERAM_DEPAN if wheel.use_as_steering else CENGKERAM_BELAKANG
		wheel.wheel_roll_influence = 0.05
	
	# Setup efek outline & UI prompt
	_setup_outline()
	_setup_ui()
	_setup_kamera_luar()
	_setup_suara()
	bekas_ban = BekasBan.new()
	add_child(bekas_ban)
	_setup_asap()
	sopir = Sopir.new()
	sopir.ae86 = self
	add_child(sopir)
	$Camera.cull_mask &= ~2 # kepala sopir
	
	# Sambungkan sinyal dari Area untuk mendeteksi player mendekat
	var area = get_node_or_null("Area")
	if area:
		area.connect("body_entered", self, "_on_Area_body_entered")
		area.connect("body_exited", self, "_on_Area_body_exited")

# Roda ada di dalam model; pindahkan ke VehicleWheel supaya ikut berputar dan berbelok
func _pasang_roda():
	var pasangan = {"VehicleWheel": "roda_fl", "VehicleWheel2": "roda_fr", "VehicleWheel3": "roda_br", "VehicleWheel4": "roda_bl"}
	for nama_wheel in pasangan:
		var roda = get_node("toyota ae86/" + pasangan[nama_wheel])
		var arah = roda.transform.basis
		roda.get_parent().remove_child(roda)
		get_node(nama_wheel).add_child(roda)
		roda.transform = Transform(arah, Vector3.ZERO)

func _setup_outline():
	var body_mesh = get_node_or_null("toyota ae86/body")
	if body_mesh and body_mesh is MeshInstance:
		var outline_mat = SpatialMaterial.new()
		outline_mat.albedo_color = Color(1.0, 0.6, 0.0) # Oranye menyala
		outline_mat.flags_unshaded = true
		
		outline_mesh = MeshInstance.new()
		# Model low-poly bersudut tajam: params_grow bikin garisnya pecah, jadi pakai mesh outline khusus
		outline_mesh.mesh = body_mesh.mesh.create_outline(0.07)
		outline_mesh.material_override = outline_mat
		outline_mesh.visible = false
		body_mesh.add_child(outline_mesh)

func _setup_ui():
	# Membuat CanvasLayer dan Label secara dinamis sebagai anak langsung dari mobil
	var cl = CanvasLayer.new()
	add_child(cl)
	
	ui_prompt = Label.new()
	ui_prompt.text = "[ E ] Masuk Mobil"
	ui_prompt.align = Label.ALIGN_CENTER
	ui_prompt.valign = Label.VALIGN_CENTER
	
	# Set posisi di tengah bawah layar
	ui_prompt.anchor_left = 0.5
	ui_prompt.anchor_right = 0.5
	ui_prompt.anchor_top = 0.8
	ui_prompt.anchor_bottom = 0.8
	ui_prompt.margin_left = -150
	ui_prompt.margin_right = 150
	ui_prompt.margin_top = -20
	ui_prompt.margin_bottom = 20
	
	# Styling teks emas premium dengan bayangan hitam agar terbaca jelas
	ui_prompt.rect_scale = Vector2(1.2, 1.2)
	ui_prompt.rect_pivot_offset = Vector2(150, 20)
	ui_prompt.add_color_override("font_color", Color(1.0, 0.85, 0.0))
	ui_prompt.add_color_override("font_color_shadow", Color(0.0, 0.0, 0.0))
	
	ui_prompt.visible = false
	cl.add_child(ui_prompt)

func _on_Area_body_entered(body):
	if body.name == "player" or body is KinematicBody:
		player_near = body
		# Aktifkan outline dan petunjuk tombol E saat player memasuki area
		if outline_mesh:
			outline_mesh.visible = true
		if ui_prompt:
			ui_prompt.visible = not Pengaturan.sentuh # di HP ada tombol MASUK sendiri

func _on_Area_body_exited(body):
	if body == player_near:
		player_near = null
		# Matikan outline dan petunjuk tombol E saat player keluar dari area
		if outline_mesh:
			outline_mesh.visible = false
		if ui_prompt:
			ui_prompt.visible = false

func _setup_kamera_luar():
	kamera_luar = Camera.new()
	kamera_luar.set_as_toplevel(true)
	kamera_luar.fov = 65.0
	kamera_luar.near = 0.3
	kamera_luar.far = 1900.0
	add_child(kamera_luar)

func _setup_suara():
	for data in [SUARA_RENDAH, SUARA_TINGGI, SUARA_DECIT]:
		data.loop_mode = AudioStreamSample.LOOP_FORWARD
		data.loop_begin = 0
		data.loop_end = data.data.size() / 2 # 16-bit mono
	suara_rendah = AudioStreamPlayer.new()
	suara_rendah.stream = SUARA_RENDAH
	add_child(suara_rendah)
	suara_tinggi = AudioStreamPlayer.new()
	suara_tinggi.stream = SUARA_TINGGI
	add_child(suara_tinggi)
	suara_starter = AudioStreamPlayer.new()
	suara_starter.stream = SUARA_STARTER
	add_child(suara_starter)
	suara_decit = AudioStreamPlayer.new()
	suara_decit.stream = SUARA_DECIT
	add_child(suara_decit)
	mesin.connect("distarter", suara_starter, "play")

# Asap ban: gumpalan bulat yang membesar lalu memudar. CPUParticles karena GLES2 tidak punya yang GPU.
func _setup_asap():
	var bahan = SpatialMaterial.new()
	bahan.flags_unshaded = true
	bahan.flags_transparent = true
	bahan.vertex_color_use_as_albedo = true
	bahan.params_billboard_mode = SpatialMaterial.BILLBOARD_PARTICLES
	bahan.albedo_texture = preload("res://ikon/asap.png")
	bahan.flags_do_not_receive_shadows = true
	var bidang = QuadMesh.new()
	bidang.size = Vector2(1, 1)
	bidang.material = bahan
	var besar = Curve.new()
	besar.add_point(Vector2(0, 0.42))
	besar.add_point(Vector2(1, 1))
	var pudar = Gradient.new()
	pudar.offsets = PoolRealArray([0.0, 0.05, 1.0])
	pudar.colors = PoolColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	for roda in [$VehicleWheel3, $VehicleWheel4]:
		var a = CPUParticles.new()
		a.mesh = bidang
		a.amount = 20 if OS.has_feature("mobile") else 38
		a.lifetime = 1.2
		a.local_coords = false
		a.emitting = false
		a.direction = Vector3.UP
		a.spread = 40.0
		a.gravity = Vector3(0, 1.2, 0)
		a.initial_velocity = 2.2
		a.initial_velocity_random = 0.5
		a.damping = 1.5
		a.angle = 180.0
		a.angle_random = 1.0
		a.scale_amount = 5.2
		a.scale_amount_random = 0.35
		a.scale_amount_curve = besar
		a.color_ramp = pudar
		a.translation = roda.translation + Vector3.DOWN * 0.5
		add_child(a)
		asap.append(a)


func _input(event):
	# Satu tekanan tombol = satu permintaan. Dijalankan di _physics_process, satu tempat untuk
	# masuk dan keluar, jadi tidak bisa lagi terbaca dua kali.
	if event.is_action_pressed("interact") and (is_driving or player_near):
		minta_interaksi = true
	if not is_driving:
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		putar_kamera(event.relative)
	elif event.is_action_pressed("ganti_kamera"):
		_pakai_kamera(not kamera_luar.current)
	elif event.is_action_pressed("reset_mobil"):
		_tegakkan()
	elif event.is_action_pressed("starter"):
		mesin.nyalakan()
		mesin.refleks = true
	elif not Pengaturan.otomatis:
		if event.is_action_pressed("gigi_naik"):
			_oper(mesin.gigi + 1)
		elif event.is_action_pressed("gigi_turun"):
			_oper(mesin.gigi - 1)
		else:
			for aksi in AKSI_GIGI:
				if event.is_action_pressed(aksi):
					_oper(AKSI_GIGI[aksi])

func putar_kamera(gerak):
	if not is_driving:
		return
	cam_yaw -= gerak.x * 0.003 * Pengaturan.sensitivitas
	cam_pitch -= gerak.y * 0.003 * Pengaturan.sensitivitas
	
	if kamera_luar.current:
		# Kamera luar bebas mengelilingi mobil, termasuk dari depan. Hanya atas dan bawah yang dibatasi.
		cam_yaw = wrapf(cam_yaw, -PI, PI)
		cam_pitch = clamp(cam_pitch, -0.36, 0.21)
		return
	# Batasi sudut tengok kanan-kiri (90 derajat) dan atas-bawah (60 derajat)
	cam_yaw = clamp(cam_yaw, -deg2rad(90), deg2rad(90))
	cam_pitch = clamp(cam_pitch, -deg2rad(60), deg2rad(60))
	
	# Set rotasi kamera: yaw dihitung dari basis depan (Y = PI)
	$Camera.rotation = Vector3(cam_pitch, PI + cam_yaw, 0.0)

func _oper(tujuan):
	match mesin.pindah(tujuan, laju_maju()):
		"kopling":
			emit_signal("pesan", "Injak kopling dulu")
		"mundur":
			emit_signal("pesan", "Berhenti dulu sebelum masuk gigi mundur")
		"kencang":
			emit_signal("pesan", "Terlalu kencang untuk gigi %d" % tujuan)

# Laju ke depan dalam meter per detik (minus = mundur)
func laju_maju():
	return linear_velocity.dot(global_transform.basis.z) / SKALA

func kmh():
	return abs(laju_maju()) * 3.6

func _process(delta):
	if is_driving:
		_ikuti_kamera_luar(delta)
		_atur_suara()

func _physics_process(delta):
	if minta_interaksi:
		minta_interaksi = false
		if not is_driving:
			if player_near:
				masuk_mobil(player_near)
		elif linear_velocity.length() / SKALA > LAJU_KELUAR:
			emit_signal("pesan", "Berhenti dulu baru keluar")
		else:
			keluar_mobil()

	if is_driving:
		_menyetir(delta)
	elif mode == RigidBody.MODE_RIGID:
		_parkir(delta)

func _menyetir(delta):
	# Pastikan mobil aktif secara fisika
	sleeping = false
	if global_transform.origin.y < -20.0:
		_ke_posisi(posisi_awal)

	var laju = laju_maju()
	var injak_gas = Input.get_action_strength("move_forward")
	var injak_rem = Input.get_action_strength("move_backward")
	if terkunci:
		injak_gas = 0.0
		injak_rem = 0.0
	if mesin.otomatis != Pengaturan.otomatis:
		mesin.otomatis = Pengaturan.otomatis
		mesin.kopling = 0.0
		# Diganti sambil jalan: giginya dipertahankan. Kalau pelan, netralkan supaya mesin tidak mati.
		if abs(laju) < 3.0 or mesin.gigi < 0:
			mesin.gigi = 0
	mesin.kopling_otomatis = Pengaturan.kopling_otomatis
	_catat_benturan(delta, laju)

	if mesin.otomatis:
		# Otomatis: S mengerem dulu, lalu mundur setelah mobil berhenti (W sebaliknya)
		if mesin.gigi != -1 and injak_rem > 0.0 and injak_gas == 0.0 and laju < 0.5:
			mesin.gigi = -1
		elif mesin.gigi == -1 and injak_gas > 0.0 and injak_rem == 0.0 and laju > -0.5:
			mesin.gigi = 1
		if mesin.gigi == -1:
			var tukar = injak_gas
			injak_gas = injak_rem
			injak_rem = tukar
	elif not mesin.kopling_otomatis:
		_injak_kopling(delta, laju)
	if not mesin.hidup and (mesin.otomatis or mesin.kopling_otomatis):
		mesin.nyalakan()
	mesin.gas = move_toward(mesin.gas, injak_gas, 4.0 * delta)
	mesin.direm = injak_rem > 0.0

	var tadinya_hidup = mesin.hidup
	var gaya = mesin.langkah(delta, laju)
	if tadinya_hidup and not mesin.hidup:
		emit_signal("pesan", "Mesin mati. Ketuk START" if Pengaturan.sentuh else "Mesin mati. Tekan F untuk menyalakan")

	# Tahan mobil di tempat kalau semua pedal dilepas dan tidak ada gigi yang menarik
	if injak_gas == 0.0 and abs(laju) < 0.3 and (mesin.gigi == 0 or mesin.kopling > 0.5):
		injak_rem = max(injak_rem, 0.3)
	var tangan = Input.is_action_pressed("rem_tangan") or terkunci
	if terkunci:
		injak_rem = 1.0
	_jalankan_roda(delta, gaya, injak_rem, tangan, laju)
	_gores_aspal(injak_rem > 0.8, tangan)

	# Hambatan udara dan ban
	var datar = Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	var v = datar.length() / SKALA
	if v > 0.01:
		add_central_force(-datar.normalized() * (HAMBATAN_UDARA * v * v + HAMBATAN_BAN * min(v * 2.0, 1.0)) * SKALA)

	# Makin kencang makin kecil belokannya, tapi banting setir balik saat selip tetap bisa penuh
	var arah = Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	var batas = MAX_STEER_ANGLE
	if abs(laju) > 3.0:
		var samping = abs(linear_velocity.dot(global_transform.basis.x)) / SKALA
		batas = min(batas, atan(JARAK_SUMBU * 11.0 / (laju * laju)) + 0.02 + atan2(samping, abs(laju)))
	var tuju = arah * batas
	_atur_drift(delta, arah, injak_gas)
	if drift > 0.0:
		# Roda depan ikut arah luncuran (banting setir balik) dengan sendirinya, pemain tinggal mengarahkan
		var luncur = -_selip()
		tuju = clamp(lerp(tuju, luncur * 0.85 + arah * 0.22, drift), -0.75, 0.75)
	steering = move_toward(steering, tuju, 2.5 * delta)
	if setir_pivot:
		setir_pivot.transform.basis = setir_awal * Basis(Vector3.UP, steering * 4.0)

# Sudut antara hadap mobil dan arah luncurnya. Plus = hidung lebih ke kiri.
func _selip():
	var maju = linear_velocity.dot(global_transform.basis.z)
	if maju < 2.0:
		return 0.0
	return -atan2(linear_velocity.dot(global_transform.basis.x), maju)

# Rem tangan melepas ban belakang sedikit demi sedikit, dan cengkeramannya juga kembali pelan-pelan.
# Selama itu putaran mobil dijaga menuju sudut drift yang wajar supaya tidak melintir.
func _atur_drift(delta, arah, injak_gas):
	var v = linear_velocity.length() / SKALA
	var selip = _selip()
	var tangan = Input.is_action_pressed("rem_tangan")
	var kencang = v > 5.0 and laju_maju() > 0.0
	if tangan and kencang:
		drift = move_toward(drift, 1.0, 3.5 * delta)
	elif not kencang:
		drift = move_toward(drift, 0.0, 2.5 * delta)
	elif abs(selip) < 0.1 and arah * selip <= 0.01:
		drift = move_toward(drift, 0.0, 2.0 * delta) # sudah lurus lagi
	elif arah == 0.0:
		drift = move_toward(drift, 0.0, 0.7 * delta)
	elif injak_gas == 0.0:
		drift = move_toward(drift, 0.0, 0.35 * delta)

	var tujuan = CENGKERAM_BELAKANG
	if drift > 0.0:
		tujuan = lerp(CENGKERAM_BELAKANG, 0.6 if tangan else 0.72, drift)
	cengkeram_belakang = move_toward(cengkeram_belakang, tujuan, (4.0 if tujuan < cengkeram_belakang else 1.0) * delta)
	for roda in [$VehicleWheel3, $VehicleWheel4]:
		roda.wheel_friction_slip = cengkeram_belakang

	# Seberapa cepat arah luncurnya berbelok
	var ke = atan2(linear_velocity.x, linear_velocity.z)
	belok_jalan = lerp(belok_jalan, clamp(wrapf(ke - arah_lalu, -PI, PI) / delta, -2.0, 2.0) if v > 2.0 else 0.0, 0.15)
	arah_lalu = ke
	if drift > 0.0 and $VehicleWheel3.is_in_contact() and $VehicleWheel4.is_in_contact():
		var ingin_selip = arah * SELIP_DRIFT * (1.0 if tangan or injak_gas > 0.0 else 0.4)
		var ingin_putar = clamp(belok_jalan + (ingin_selip - selip) * 2.8, -1.9, 1.9)
		var inersia = MASSA * 12.0
		add_torque(Vector3.UP * clamp((ingin_putar - angular_velocity.y) * 4.0, -6.0, 6.0) * inersia * drift)
		if v > 0.1:
			add_central_force(linear_velocity.normalized() * MASSA * SKALA * DORONG_DRIFT * injak_gas * drift * clamp(abs(selip) / 0.4, 0.0, 1.0))

# Ban yang menggeser meninggalkan jejak di aspal
func _gores_aspal(direm_penuh, tangan):
	var i = 0
	var paling = 0.0
	for roda in [$VehicleWheel, $VehicleWheel2, $VehicleWheel3, $VehicleWheel4]:
		var belakang = i >= 2
		var letak = roda.global_transform.origin
		var v = linear_velocity + angular_velocity.cross(letak - global_transform.origin)
		v.y = 0.0
		var laju_ban = v.length() / SKALA
		var kuat = 0.0
		if roda.is_in_contact() and laju_ban > 1.5:
			var samping = abs(v.dot(global_transform.basis.x.rotated(Vector3.UP, steering if not belakang else 0.0))) / SKALA
			kuat = clamp((samping - 0.9) / 2.5, 0.0, 1.0) * (1.0 if belakang else 0.5)
			if belakang and tangan:
				kuat = max(kuat, 0.85)
			elif direm_penuh and laju_ban > 6.0:
				kuat = max(kuat, 0.45)
		elif belakang and roda.is_in_contact() and mesin.gas > 0.8 and roda.get_skidinfo() < 0.4:
			kuat = 0.5
		if kuat > 0.08:
			bekas_ban.gores(i, letak + Vector3.DOWN * (roda.wheel_radius - 0.22), v if laju_ban > 0.5 else global_transform.basis.z, kuat)
		else:
			bekas_ban.putus(i)
		paling = max(paling, kuat)
		if belakang:
			asap[i - 2].emitting = kuat > 0.3
		i += 1
	decit = move_toward(decit, paling, 0.12)

# Benturan = menyentuh tembok atau mobil lain, atau lajunya berubah mendadak
func _catat_benturan(delta, laju):
	sisa_benturan = max(0.0, sisa_benturan - delta)
	var nempel = not get_colliding_bodies().empty()
	if abs(laju - laju_lalu) > 0.8 or nempel:
		sisa_benturan = 0.5
	var ubah = (linear_velocity - kecepatan_lalu).length() / SKALA
	kecepatan_lalu = linear_velocity
	if nempel and ubah > 0.8 and ubah < 60.0:
		emit_signal("nabrak", ubah)
	laju_lalu = laju

# Kopling yang harus diinjak sendiri
func _injak_kopling(delta, laju):
	var pedal = Input.get_action_strength("kopling")
	if pedal > 0.0:
		mesin.refleks = false
	elif sisa_benturan > 0.0 and mesin.hidup and mesin.gigi != 0 and mesin.rpm < 1100.0:
		# Sopir refleks menginjak kopling waktu mobilnya tertahan, jadi mesin tidak mati.
		# Injak gas untuk jalan lagi.
		mesin.refleks = true
	elif mesin.refleks and mesin.gigi != 0 and mesin.kopling == 0.0 and abs(laju) > 2.0:
		mesin.refleks = false
	if not mesin.refleks:
		# Cepat diinjak, dilepas pelan saat mulai jalan supaya mesin tidak kaget
		var tempo = 8.0 if pedal > mesin.kopling else (1.25 if abs(laju) < 3.0 else 3.5)
		mesin.kopling = move_toward(mesin.kopling, pedal, tempo * delta)

# gaya dalam Newton asli; brake di Godot adalah impuls per langkah fisika
func _jalankan_roda(delta, gaya, injak_rem, tangan, laju):
	var depan = injak_rem * REM_MAKS * 0.65
	var belakang = injak_rem * REM_MAKS * 0.35
	if tangan:
		belakang = max(belakang, lerp(REM_TANGAN, REM_TANGAN_DRIFT, clamp((abs(laju) - 3.0) / 3.0, 0.0, 1.0)))
	var mengerem = depan + belakang > 0.0
	if mengerem:
		# Roda yang direm tidak memakai engine_force, jadi engine brake dijumlahkan ke remnya
		belakang += max(0.0, -gaya * sign(laju))
		# Jangan lebih kuat dari yang dibutuhkan untuk berhenti, supaya mobil tidak bergetar
		var cukup = MASSA * linear_velocity.length() / SKALA / delta
		var kali = min(1.0, cukup / (depan + belakang))
		depan *= kali
		belakang *= kali
	for roda in [$VehicleWheel, $VehicleWheel2]:
		roda.brake = depan / 2.0 * SKALA * delta
	for roda in [$VehicleWheel3, $VehicleWheel4]:
		roda.engine_force = 0.0 if mengerem else gaya / 2.0 * SKALA
		roda.brake = belakang / 2.0 * SKALA * delta

# Setelah ditinggal, tunggu mobil benar-benar berhenti baru dikunci seperti tembok
func _parkir(delta):
	_jalankan_roda(delta, 0.0, 1.0, true, laju_maju())
	steering = move_toward(steering, 0.0, 2.5 * delta)
	lama_diam = lama_diam + delta if linear_velocity.length() < 0.3 else 0.0
	if lama_diam > 0.3 or global_transform.origin.y < -20.0:
		if global_transform.origin.y < -20.0:
			_ke_posisi(posisi_awal)
		mode = RigidBody.MODE_STATIC

# Berdirikan lagi mobil yang terguling atau tersangkut
func _tegakkan():
	if linear_velocity.length() / SKALA > LAJU_KELUAR:
		emit_signal("pesan", "Berhenti dulu baru dibalikkan")
		return
	var depan = global_transform.basis.z
	var tujuan = Transform(Basis(Vector3.UP, atan2(depan.x, depan.z)), global_transform.origin + Vector3.UP * 1.5)
	_ke_posisi(tujuan)

func _ke_posisi(tujuan):
	global_transform = tujuan
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	drift = 0.0
	cengkeram_belakang = CENGKERAM_BELAKANG

func _pakai_kamera(luar):
	cam_yaw = 0.0
	cam_pitch = 0.0
	$Camera.rotation = Vector3(0, PI, 0)
	if luar:
		hadap_kamera = _hadap()
		kamera_luar.global_transform = _tujuan_kamera_luar()
	kamera_luar.current = luar
	$Camera.current = not luar

func _hadap():
	var depan = global_transform.basis.z
	return atan2(depan.x, depan.z)

# Kamera mengelilingi mobil pada jarak tetap. cam_yaw 0 = dari belakang, PI = dari depan.
func _tujuan_kamera_luar():
	var pusat = global_transform.origin + Vector3.UP * 2.2
	var naik = clamp(0.24 - cam_pitch, 0.03, 0.6)
	var arah = Vector3(0, sin(naik), -cos(naik)).rotated(Vector3.UP, hadap_kamera + cam_yaw)
	var tujuan = pusat + arah * 15.5
	# Jangan sampai kamera masuk ke dalam gedung
	var kena = get_world().direct_space_state.intersect_ray(pusat, tujuan, [self])
	if kena:
		tujuan = kena.position - arah * 0.6
	return Transform(Basis(), tujuan).looking_at(pusat + Vector3.UP * 0.8, Vector3.UP)

func _ikuti_kamera_luar(delta):
	if kamera_luar.current:
		# Yang dihaluskan cuma belokan mobilnya, jadi geseran mouse atau jari tetap langsung terasa
		hadap_kamera = lerp_angle(hadap_kamera, _hadap(), min(1.0, delta * 5.0))
		kamera_luar.global_transform = _tujuan_kamera_luar()

func _atur_suara():
	var bunyi = mesin.rpm > 100.0
	for pemutar in [suara_rendah, suara_tinggi]:
		if pemutar.playing != bunyi:
			pemutar.playing = bunyi
	var tinggi = clamp((mesin.rpm - 2200.0) / 2200.0, 0.0, 1.0)
	var keras = lerp(0.55, 0.8, mesin.gas)
	suara_rendah.pitch_scale = max(0.1, mesin.rpm / 1500.0)
	suara_tinggi.pitch_scale = max(0.1, mesin.rpm / 4800.0)
	suara_rendah.volume_db = linear2db(max(0.001, keras * (1.0 - tinggi)))
	suara_tinggi.volume_db = linear2db(max(0.001, keras * tinggi))
	var berdecit = decit > 0.05
	if suara_decit.playing != berdecit:
		suara_decit.playing = berdecit
	suara_decit.volume_db = linear2db(max(0.001, decit * 0.4))
	suara_decit.pitch_scale = 0.88 + 0.2 * clamp(linear_velocity.length() / SKALA / 20.0, 0.0, 1.0)

var cam_yaw = 0.0
var cam_pitch = 0.0
var hadap_kamera = 0.0

func masuk_mobil(node_player):
	player_karakter = node_player
	is_driving = true
	cam_yaw = 0.0
	cam_pitch = 0.0
	
	# Matikan outline & UI prompt
	if outline_mesh:
		outline_mesh.visible = false
	if ui_prompt:
		ui_prompt.visible = false
		
	mesin.gigi = 0
	mesin.kopling = 0.0
	mesin.refleks = false
	sisa_benturan = 0.0
	laju_lalu = 0.0
	mesin.nyalakan()
	
	# Ubah ke mode RIGID agar mobil bisa bergerak dinamis menggunakan fisika
	mode = RigidBody.MODE_RIGID
	sleeping = false
	
	# Sembunyikan player seutuhnya agar tidak menghalangi kamera
	node_player.visible = false
	node_player.set_physics_process(false)
	node_player.set_process(false)
	
	var player_head = node_player.get_node_or_null("head")
	if player_head:
		player_head.set_process_input(false)
		
	if node_player.has_node("CollisionShape"):
		node_player.get_node("CollisionShape").disabled = true
		
	# Aktifkan kamera kabin mobil dan reset arah pandang lurus ke depan
	var cam = get_node_or_null("Camera")
	if cam:
		cam.rotation = Vector3(0, PI, 0)
		cam.current = true

func keluar_mobil():
	if player_karakter == null:
		return
		
	is_driving = false
	var p = player_karakter
	player_karakter = null
	
	# Tampilkan kembali player seutuhnya
	p.visible = true
	p.set_physics_process(true)
	p.set_process(true)
	
	var player_head = p.get_node_or_null("head")
	if player_head:
		player_head.set_process_input(true)
		
	if p.has_node("CollisionShape"):
		p.get_node("CollisionShape").disabled = false
		
	# Kembalikan kamera ke player
	p.pakai_kamera()
		
	p.global_transform.origin = _tempat_keluar(p)
	
	mesin.matikan()
	mesin.rpm = 0.0
	suara_rendah.stop()
	suara_tinggi.stop()
	suara_starter.stop()
	
	drift = 0.0
	decit = 0.0
	suara_decit.stop()
	for a in asap:
		a.emitting = false
	for i in range(4):
		bekas_ban.putus(i)
	
	# Setelah berhenti total, _parkir() mengunci mobil ke mode STATIC
	lama_diam = 0.0

# Turun di sisi pintu sopir. Kalau terhalang, coba sisi lain, belakang, depan, lalu atap.
func _tempat_keluar(p):
	var z = global_transform.basis.z
	var maju = Vector3(z.x, 0.0, z.z).normalized()
	var kanan = maju.cross(Vector3.UP)
	var bentuk = p.get_node("CollisionShape")
	var cari = PhysicsShapeQueryParameters.new()
	cari.set_shape(bentuk.shape)
	cari.exclude = [p]
	for geser in [kanan * 3.8, kanan * -3.8, maju * -7.5, maju * 7.5]:
		var titik = global_transform.origin + geser + Vector3.UP
		cari.transform = Transform(bentuk.transform.basis, titik + bentuk.transform.origin)
		if get_world().direct_space_state.intersect_shape(cari, 1).empty():
			return titik
	return global_transform.origin + Vector3.UP * 4.0

