extends Node
## Audio — BGM & SFX global (autoload "Audio").
## Volume BGM/SFX diatur dari Settings (slider 0–100) dan disimpan di user://pengaturan.cfg.
## SEMUA audio di sini buatan Nael. Folder "Sample" di Drive TIDAK dipakai (cuma referensi).
## File yang belum ada dilewati diam-diam: tinggal taruh filenya, otomatis bunyi.

const FILE_PENGATURAN := "user://pengaturan.cfg"

const BGM := {
	"ambien": "res://audio/bgm/ambien_jangkrik.ogg",  # main menu, prolog, ending
	"inspeksi": "res://audio/bgm/bgm_inspeksi.ogg",  # jualan di food truck
	"battle": "res://audio/bgm/bgm_battle.ogg",  # mode battle
}
const SFX := {
	"klik": ["res://audio/sfx/button_click.wav"],
	"pelanggan": ["res://audio/sfx/bel_pelanggan.wav"],  # pembeli datang
	"bel": ["res://audio/sfx/bell_ding.wav"],  # laporan akhir hari / contoh volume
	"sizzle": ["res://audio/sfx/pan_sizzle.wav"],  # SAJIKAN
	"koin": ["res://audio/sfx/coin.wav"],  # uang masuk
	"kertas": ["res://audio/sfx/kertas.wav"],  # buka KTP / Rulebook
	"sos": ["res://audio/sfx/sos_alarm.wav"],
	"pukul": ["res://audio/sfx/pan_hit.wav"],
	"alomani_mukul": ["res://audio/sfx/anomali_mukul.wav"],  # Alomani menyerang Bang Jaka
	"heal": ["res://audio/sfx/heal_makan.wav"],
	"mesin": ["res://audio/sfx/starter_mobil_rusak.wav"],  # prolog panel 2
}

var volume_bgm := 80.0  # 0–100
var volume_sfx := 80.0

var _pemutar_bgm: AudioStreamPlayer
var _pemutar_sfx: Array[AudioStreamPlayer] = []
var _cache := {}
var _bgm_aktif := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Bus BGM & SFX sudah didefinisikan di res://default_bus_layout.tres (wajib untuk Web).
	# _siapkan_bus() hanya cadangan kalau file layout itu hilang.
	_siapkan_bus("BGM")
	_siapkan_bus("SFX")
	_pemutar_bgm = AudioStreamPlayer.new()
	_pemutar_bgm.bus = "BGM"
	add_child(_pemutar_bgm)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pemutar_sfx.append(p)
	muat_pengaturan()
	# Semua tombol di game otomatis bunyi "klik" (kalau filenya sudah ada).
	get_tree().node_added.connect(_on_node_added)


func _siapkan_bus(nama: String) -> void:
	if AudioServer.get_bus_index(nama) == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, nama)
		AudioServer.set_bus_send(i, "Master")


# ---------------------------------------------------------------- Putar
func putar_bgm(kunci: String) -> void:
	if _bgm_aktif == kunci and _pemutar_bgm.playing:
		return
	var s := _muat(BGM.get(kunci, ""))
	if s == null:
		return
	if s is AudioStreamOggVorbis:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_bgm_aktif = kunci
	_pemutar_bgm.stream = s
	_pemutar_bgm.play()


func stop_bgm() -> void:
	_bgm_aktif = ""
	_pemutar_bgm.stop()


func putar_sfx(kunci: String) -> void:
	var s: AudioStream = null
	for path in SFX.get(kunci, []):
		s = _muat(path)
		if s != null:
			break
	if s == null:
		return
	for p in _pemutar_sfx:
		if not p.playing:
			p.stream = s
			p.play()
			return
	_pemutar_sfx[0].stream = s
	_pemutar_sfx[0].play()


func _muat(path: String) -> AudioStream:
	if path == "":
		return null
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


func _on_node_added(n: Node) -> void:
	if n is BaseButton and not n.has_meta("tanpa_klik"):
		if not n.pressed.is_connected(putar_sfx):
			n.pressed.connect(putar_sfx.bind("klik"))


# ---------------------------------------------------------------- Volume
func set_volume(bus: String, nilai: float) -> void:
	nilai = clampf(nilai, 0.0, 100.0)
	if bus == "BGM":
		volume_bgm = nilai
	else:
		volume_sfx = nilai
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, nilai <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(nilai, 0.001) / 100.0))


func simpan_pengaturan() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "bgm", volume_bgm)
	cfg.set_value("audio", "sfx", volume_sfx)
	cfg.save(FILE_PENGATURAN)


func muat_pengaturan() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE_PENGATURAN) == OK:
		volume_bgm = cfg.get_value("audio", "bgm", volume_bgm)
		volume_sfx = cfg.get_value("audio", "sfx", volume_sfx)
	set_volume("BGM", volume_bgm)
	set_volume("SFX", volume_sfx)
