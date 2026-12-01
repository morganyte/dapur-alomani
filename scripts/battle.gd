extends Control
## Battle turn-based (placeholder visual) — Dapur Alomani.
## Dipanggil inspeksi.gd saat SOS ditekan pada Alomani. Selesai -> emit selesai(menang).
## Angka diambil dari GameState (baseline GDD v7, nanti di-balance Abdan).

signal selesai(menang: bool)

const DESKRIPSI_CIRI := {
	"mata_glitch": "matanya berkedip glitch",
	"jari_6": "tangannya berjari 6",
}

var jeda := 0.8  # detik sebelum Alomani menyerang balik. Tes otomatis mengisi 0.
var hp_alomani := 20
var hp_alomani_maks := 20
var serangan_alomani := 5
var kepedesan := false  # debuff dari Lempar: serangan Alomani berikutnya -50%
var giliran_pemain := true
var nama_alomani := "Alomani"
var teks_alomani := "ALOMANI"


func siapkan(p: Dictionary) -> void:
	var h := GameState.hari
	hp_alomani_maks = GameState.hp_alomani(h)
	hp_alomani = hp_alomani_maks
	serangan_alomani = GameState.serangan_alomani(h)
	nama_alomani = "%s (Alomani)" % p["nama"]
	var ciri: String = DESKRIPSI_CIRI.get(p["ciri_fisik_alomani"], "wujud aslinya terlihat")
	teks_alomani = "ALOMANI\n%s\n\n[sprite battle placeholder]\n%s" % [p["nama"], ciri]


func _ready() -> void:
	%TombolPukul.pressed.connect(_aksi.bind("pukul"))
	%TombolLempar.pressed.connect(_aksi.bind("lempar"))
	%TombolSembuh.pressed.connect(_aksi.bind("sembuh"))
	%LabelNamaAlomani.text = nama_alomani
	%LabelAlomani.text = teks_alomani
	%LabelLog.text = "%s menyerang! Lawan pakai peralatan dapur!" % nama_alomani
	_perbarui_hud()


# ---------------------------------------------------------------- Giliran pemain
func _aksi(jenis: String) -> void:
	if not giliran_pemain:
		return
	match jenis:
		"pukul":
			hp_alomani -= GameState.DMG_PUKUL
			%LabelLog.text = "Bang Jaka memukul pakai wajan! -%d HP" % GameState.DMG_PUKUL
			_kedip(%Alomani)
		"lempar":
			hp_alomani -= GameState.DMG_LEMPAR
			kepedesan = true
			%LabelLog.text = "Bang Jaka melempar bumbu! -%d HP. Alomani KEPEDESAN (serangan berikutnya -50%%)" % GameState.DMG_LEMPAR
			_kedip(%Alomani)
		"sembuh":
			if GameState.stok_makanan <= 0:
				%LabelLog.text = "Stok makanan habis! Pilih aksi lain."
				return
			GameState.stok_makanan -= 1
			var sebelum := GameState.hp
			GameState.hp = mini(GameState.hp + GameState.HEAL_MAKANAN, GameState.HP_MAKS)
			%LabelLog.text = "Bang Jaka makan dulu. +%d HP (stok tersisa %d)" % [GameState.hp - sebelum, GameState.stok_makanan]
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
	_kedip(%Player)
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
	%LabelGiliran.text = "GILIRAN: Bang Jaka!" if giliran_pemain else "GILIRAN: Alomani..."
	for t in [%TombolPukul, %TombolLempar, %TombolSembuh]:
		t.disabled = not giliran_pemain
	%TombolSembuh.disabled = not giliran_pemain or GameState.stok_makanan <= 0


func _kedip(node: CanvasItem) -> void:
	# Placeholder efek "darah/effect" di sketsa: kedip merah sebentar.
	node.modulate = Color(1, 0.3, 0.3)
	var tw := create_tween()
	tw.tween_property(node, "modulate", Color.WHITE, 0.35)
