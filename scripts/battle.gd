extends Control
## Battle turn-based — Dapur Alomani.
## Dipanggil inspeksi.gd saat SOS ditekan pada Alomani. Selesai -> emit selesai(menang).
## Angka dari GameState (spesifikasi final Abdan). Shortcut keyboard: 1 / 2 / 3.

signal selesai(menang: bool)

var jeda := 0.8  # detik sebelum Alomani menyerang balik. Tes otomatis mengisi 0.
var hp_alomani := 20
var hp_alomani_maks := 20
var serangan_alomani := 5
var kepedesan := false  # debuff dari Lempar: serangan Alomani berikutnya -50%
var giliran_pemain := true
var nama_alomani := "Alomani"
var _pembeli := {}


func siapkan(p: Dictionary) -> void:
	_pembeli = p
	var h := GameState.hari
	hp_alomani_maks = GameState.hp_alomani(h)
	hp_alomani = hp_alomani_maks
	serangan_alomani = GameState.serangan_alomani(h)
	nama_alomani = "%s (Alomani)" % p["nama"]


func _ready() -> void:
	Audio.putar_bgm("battle")
	%TombolPukul.text = "1. Pukul (Wajan)\n%d DMG" % GameState.DMG_PUKUL
	%TombolLempar.text = "2. Lempar (Bumbu)\n%d DMG + Lemahkan" % GameState.DMG_LEMPAR
	%TombolSembuh.text = "3. Sembuh (Makanan)\n+%d HP" % GameState.HEAL_MAKANAN
	%TombolPukul.pressed.connect(_aksi.bind("pukul"))
	%TombolLempar.pressed.connect(_aksi.bind("lempar"))
	%TombolSembuh.pressed.connect(_aksi.bind("sembuh"))
	%LabelNamaAlomani.text = nama_alomani.to_upper()
	if not _pembeli.is_empty():
		GameState.pasang_karakter(%AloBase, %AloBaju, %AloKepala, _pembeli, %AloAksesori)
		# Alomani berwajah head_03 berubah ke wujud asli: Ambacong (aset Rakan)
		var ambacong: bool = _pembeli["wajah_id"] == "head_03"
		%AloAmbacong.visible = ambacong
		if ambacong:
			%Alomani.modulate = Color.WHITE
		for n in [%AloBase, %AloBaju, %AloKepala, %AloAksesori]:
			n.visible = not ambacong
	%LabelLog.text = "%s menunjukkan wujud aslinya! Lawan pakai peralatan dapur!" % _pembeli.get("nama", "Pembeli")
	_perbarui_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _aksi("pukul")
			KEY_2: _aksi("lempar")
			KEY_3: _aksi("sembuh")


# ---------------------------------------------------------------- Giliran pemain
const TEKSTUR_AKSI := {
	"pukul": preload("res://art/battle/wajan.png"),
	"lempar": preload("res://art/prop/sambal.png"),
	"sembuh": preload("res://art/prop/nasi.png"),
}


func _aksi(jenis: String) -> void:
	if not giliran_pemain:
		return
	if jenis == "sembuh" and GameState.stok_makanan <= 0:
		%LabelLog.text = "Stok makanan habis! Pilih aksi lain."
		return
	giliran_pemain = false
	_perbarui_hud()
	if jeda > 0.0:
		await _animasi_serang(jenis)  # tes otomatis (jeda 0) melewati animasi
	match jenis:
		"pukul":
			hp_alomani -= GameState.DMG_PUKUL
			%LabelLog.text = "Bang Jaka memukul pakai wajan! -%d HP" % GameState.DMG_PUKUL
			_kena(%Alomani)
		"lempar":
			hp_alomani -= GameState.DMG_LEMPAR
			kepedesan = true
			%LabelLog.text = "Bang Jaka melempar sambal! -%d HP. Alomani KEPEDESAN!" % GameState.DMG_LEMPAR
			_kena(%Alomani, Color(1.0, 0.45, 0.2))
		"sembuh":
			GameState.stok_makanan -= 1
			var sebelum := GameState.hp
			GameState.hp = mini(GameState.hp + GameState.HEAL_MAKANAN, GameState.HP_MAKS)
			%LabelLog.text = "Bang Jaka makan nasi dulu. +%d HP (stok tersisa %d)" % [GameState.hp - sebelum, GameState.stok_makanan]
	hp_alomani = maxi(hp_alomani, 0)
	_perbarui_hud()
	if hp_alomani <= 0:
		%LabelLog.text += "\nAlomani kabur ketakutan!"
		_selesai(true)
		return
	if jeda > 0.0:
		await get_tree().create_timer(jeda).timeout
	_giliran_alomani()


## Animasi serangan Bang Jaka: wajan diayun & menghantam, sambal dilempar melengkung, nasi dimakan.
func _animasi_serang(jenis: String) -> void:
	var p := TextureRect.new()
	p.texture = TEKSTUR_AKSI[jenis]
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(150, 90) if jenis == "pukul" else Vector2(90, 80)
	p.pivot_offset = p.size / 2.0
	add_child(p)
	var tangan: Vector2 = %Player.position + Vector2(%Player.size.x * 0.75, %Player.size.y * 0.32) - p.size / 2.0
	var sasaran: Vector2 = %Alomani.position + %Alomani.size * Vector2(0.5, 0.3) - p.size / 2.0
	var asal_jaka: Vector2 = %Player.position
	match jenis:
		"pukul":
			# Bang Jaka maju, wajan terbang mengayun lalu MENGHANTAM kepala Alomani
			p.position = tangan
			p.rotation = -1.2
			var tw := create_tween()
			tw.tween_property(%Player, "position:x", asal_jaka.x + 60.0, 0.15)
			tw.parallel().tween_property(p, "position", sasaran, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(p, "rotation", 0.9, 0.28)
			await tw.finished
			Audio.putar_sfx("pukul")
			_bintang(sasaran + p.size / 2.0, Color(1, 0.95, 0.5))
			var tw2 := create_tween()
			tw2.tween_property(p, "rotation", 0.3, 0.08)
			tw2.tween_property(p, "position", sasaran + Vector2(-40, -30), 0.12)
			tw2.parallel().tween_property(p, "modulate:a", 0.0, 0.25)
			tw2.parallel().tween_property(%Player, "position:x", asal_jaka.x, 0.25)
			await tw2.finished
		"lempar":
			# Mangkuk sambal dilempar melengkung, pecah jadi cipratan merah
			p.position = tangan
			var tw := create_tween()
			tw.tween_method(func(t: float):
				p.position = tangan.lerp(sasaran, t) + Vector2(0, -170.0 * 4.0 * t * (1.0 - t))
				p.rotation = t * TAU * 1.2, 0.0, 1.0, 0.5)
			await tw.finished
			_bintang(sasaran + p.size / 2.0, Color(0.85, 0.08, 0.05))
			var tw2 := create_tween().set_parallel()
			tw2.tween_property(p, "scale", Vector2(1.8, 1.8), 0.2)
			tw2.tween_property(p, "modulate", Color(1, 0.2, 0.1, 0.0), 0.3)
			await tw2.finished
		"sembuh":
			# Sepiring nasi muncul di atas Bang Jaka, lalu "dimakan" (mengecil) + kilau hijau
			p.position = %Player.position + Vector2(%Player.size.x / 2.0 - p.size.x / 2.0, -70)
			p.scale = Vector2(0.3, 0.3)
			var tw := create_tween()
			tw.tween_property(p, "scale", Vector2(1.1, 1.1), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.2)
			tw.tween_property(p, "position", %Player.position + Vector2(%Player.size.x / 2.0 - p.size.x / 2.0, 40), 0.25)
			tw.parallel().tween_property(p, "scale", Vector2(0.2, 0.2), 0.25)
			tw.parallel().tween_property(p, "modulate:a", 0.0, 0.25)
			await tw.finished
			Audio.putar_sfx("heal")
			var warna: Color = %Player.modulate
			%Player.modulate = Color(0.6, 1.6, 0.7)
			create_tween().tween_property(%Player, "modulate", warna, 0.4)
	p.queue_free()


## Efek percikan sederhana (titik-titik berhamburan) di titik tumbukan.
func _bintang(pusat: Vector2, warna: Color) -> void:
	for i in 10:
		var c := ColorRect.new()
		c.color = warna
		c.size = Vector2(10, 10)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.position = pusat
		add_child(c)
		var arah := Vector2.RIGHT.rotated(TAU * i / 10.0 + randf() * 0.4) * randf_range(50, 110)
		var tw := create_tween().set_parallel()
		tw.tween_property(c, "position", pusat + arah, 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate:a", 0.0, 0.35)
		tw.chain().tween_callback(c.queue_free)


# ---------------------------------------------------------------- Giliran Alomani
func _giliran_alomani() -> void:
	var dmg := serangan_alomani
	var catatan := ""
	if kepedesan:
		dmg = int(ceil(dmg / 2.0))
		kepedesan = false
		catatan = " (kepedesan, serangan melemah)"
	if jeda > 0.0:
		# Alomani menerjang ke arah Bang Jaka
		var asal: Vector2 = %Alomani.position
		var tw := create_tween()
		tw.tween_property(%Alomani, "position:x", asal.x - 140.0, 0.18).set_ease(Tween.EASE_IN)
		tw.tween_property(%Alomani, "position:x", asal.x, 0.25)
		await get_tree().create_timer(0.18).timeout
	GameState.hp = maxi(GameState.hp - dmg, 0)
	%LabelLog.text = "%s menyerang! -%d HP%s" % [nama_alomani, dmg, catatan]
	_kena(%Player)
	if GameState.hp <= 0:
		%LabelLog.text += "\nBang Jaka tumbang..."
		_perbarui_hud()
		_selesai(false)
		return
	giliran_pemain = true
	_perbarui_hud()


func _selesai(menang: bool) -> void:
	giliran_pemain = false
	_perbarui_hud()
	if menang and jeda > 0.0:
		var tw := create_tween()
		tw.tween_property(%Alomani, "modulate:a", 0.0, 0.6)  # Alomani kabur
	if jeda > 0.0:
		await get_tree().create_timer(jeda * 1.5).timeout
	selesai.emit(menang)


# ---------------------------------------------------------------- UI
func _perbarui_hud() -> void:
	%BarHPPlayer.max_value = GameState.HP_MAKS
	%BarHPPlayer.value = GameState.hp
	%LabelHPPlayer.text = "HP %d / %d   •   Stok makanan: %d" % [GameState.hp, GameState.HP_MAKS, GameState.stok_makanan]
	%BarHPAlomani.max_value = hp_alomani_maks
	%BarHPAlomani.value = hp_alomani
	%LabelHPAlomani.text = "HP %d / %d" % [hp_alomani, hp_alomani_maks]
	%LabelKepedesan.visible = kepedesan
	%LabelGiliran.text = "GILIRAN:\nBang Jaka!" if giliran_pemain else "GILIRAN:\nAlomani..."
	for t in [%TombolPukul, %TombolLempar, %TombolSembuh]:
		t.disabled = not giliran_pemain
	%TombolSembuh.disabled = not giliran_pemain or GameState.stok_makanan <= 0


func _kena(node: Control, warna_kena := Color(1, 0.3, 0.3)) -> void:
	# Efek kena serang: kedip merah + getar (placeholder efek "darah" di sketsa Abdan).
	var warna_asal := node.modulate
	node.modulate = Color(warna_kena.r, warna_kena.g, warna_kena.b, warna_asal.a)
	var asal := node.position
	var tw := create_tween()
	tw.tween_property(node, "position", asal + Vector2(10, 0), 0.04)
	tw.tween_property(node, "position", asal - Vector2(10, 0), 0.06)
	tw.tween_property(node, "position", asal, 0.04)
	tw.parallel().tween_property(node, "modulate", warna_asal, 0.35)
