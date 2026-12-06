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
func _aksi(jenis: String) -> void:
	if not giliran_pemain:
		return
	match jenis:
		"pukul":
			hp_alomani -= GameState.DMG_PUKUL
			%LabelLog.text = "Bang Jaka memukul pakai wajan! -%d HP" % GameState.DMG_PUKUL
			Audio.putar_sfx("pukul")
			_kena(%Alomani)
		"lempar":
			hp_alomani -= GameState.DMG_LEMPAR
			kepedesan = true
			%LabelLog.text = "Bang Jaka melempar bumbu! -%d HP. Alomani KEPEDESAN!" % GameState.DMG_LEMPAR
			_kena(%Alomani)
		"sembuh":
			if GameState.stok_makanan <= 0:
				%LabelLog.text = "Stok makanan habis! Pilih aksi lain."
				return
			GameState.stok_makanan -= 1
			var sebelum := GameState.hp
			GameState.hp = mini(GameState.hp + GameState.HEAL_MAKANAN, GameState.HP_MAKS)
			%LabelLog.text = "Bang Jaka makan dulu. +%d HP (stok tersisa %d)" % [GameState.hp - sebelum, GameState.stok_makanan]
			Audio.putar_sfx("heal")
	hp_alomani = maxi(hp_alomani, 0)
	_perbarui_hud()
	if hp_alomani <= 0:
		%LabelLog.text += "\nAlomani kabur ketakutan!"
		_selesai(true)
		return
	giliran_pemain = false
	_perbarui_hud()
	if jeda > 0.0:
		await get_tree().create_timer(jeda).timeout
	_giliran_alomani()


# ---------------------------------------------------------------- Giliran Alomani
func _giliran_alomani() -> void:
	var dmg := serangan_alomani
	var catatan := ""
	if kepedesan:
		dmg = int(ceil(dmg / 2.0))
		kepedesan = false
		catatan = " (kepedesan, serangan melemah)"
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


func _kena(node: Control) -> void:
	# Efek kena serang: kedip merah + getar (placeholder efek "darah" di sketsa Abdan).
	var warna_asal := node.modulate
	node.modulate = Color(1, 0.3, 0.3, warna_asal.a)
	var asal := node.position
	var tw := create_tween()
	tw.tween_property(node, "position", asal + Vector2(10, 0), 0.04)
	tw.tween_property(node, "position", asal - Vector2(10, 0), 0.06)
	tw.tween_property(node, "position", asal, 0.04)
	tw.parallel().tween_property(node, "modulate", warna_asal, 0.35)
