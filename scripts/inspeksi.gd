extends Control
## Layar food truck (placeholder) — Dapur Alomani. Layout mengikuti sketsa Abdan + GDD v7.
## Alur: Briefing hari -> tiap pembeli: inspeksi -> (SOS) atau (pilih 3 bahan -> SAJIKAN)
##       -> hasil -> ... -> Laporan Akhir Hari -> hari berikutnya -> Ending.
## Visual masih placeholder: kotak & teks. Nanti diganti aset Rakan (Siluet -> sprite modular, dll.).
## SOS ke Alomani membuka scene battle (scenes/battle.tscn).

enum Fase { BRIEFING, INSPEKSI, HASIL, LAPORAN, ENDING, BATTLE, GAME_OVER }

const BattleScene := preload("res://scenes/battle.tscn")

const DEBUG := true  # tampilkan hitungan kesalahan untuk testing. Set false sebelum submit!

const DAFTAR_BAHAN := ["Nasi", "Mie", "Telur", "Ayam", "Kecap", "Sambal"]
const DESKRIPSI_CIRI := {
	"mata_glitch": "Matanya sesekali berkedip glitch.",
	"jari_6": "Tangan yang memegang KTP punya 6 jari.",
	"kulit_biru": "Kulitnya kebiruan.",
	"tanpa_bayangan": "Tidak punya bayangan.",
}
const NAMA_AKSESORI := {
	"none": "-", "acc_01": "topi", "acc_02": "kacamata hitam", "acc_03": "syal", "acc_04": "masker",
}
const DIALOG_SALAH_TUDUH_DEFAULT := "Woi apaan dah?! Gua warga sini asli, Bang!"
const TEKS_ENDING := {
	"1": "ENDING 1 — Diderek Keluar Zona\nUang cukup, mobil derek datang. Bang Jaka keluar dari zona karantina dan lanjut usaha!",
	"2A": "ENDING 2A — Diserbu Alomani\nTerlalu banyak Alomani lolos. Mereka datang tiap malam minta makan gratis sampai modal habis.",
	"2B": "ENDING 2B — Disegel Polisi\nTerlalu banyak warga dituduh. Polisi datang dan menyegel food truck.",
	"2C": "ENDING 2C — Terjebak Mogok\nLapak aman, tapi uang tidak cukup untuk ongkos derek. Bang Jaka terjebak saat lockdown penuh.",
}

var fase: Fase = Fase.BRIEFING
var antrean: Array[Dictionary] = []
var indeks := 0
var statistik := {}
var piring: Array[String] = []
var sisa_kesabaran := 0.0
var tombol_bahan := {}  # nama bahan -> Button
var jeda_battle := 0.8  # tes otomatis mengisi 0
var battle_aktif: Node = null


func _ready() -> void:
	%TombolSOS.pressed.connect(_on_sos)
	%TombolSajikan.pressed.connect(_on_sajikan)
	%TombolLanjut.pressed.connect(_on_lanjut)
	%TombolKTP.pressed.connect(_toggle_ktp)
	%TombolTangan.pressed.connect(_toggle_ktp)
	%TombolTutupKTP.pressed.connect(_toggle_ktp)
	%TombolRulebook.pressed.connect(_toggle_rulebook)
	%TombolTutupRulebook.pressed.connect(_toggle_rulebook)
	%LabelDebug.visible = DEBUG
	var gaya_dipilih := StyleBoxFlat.new()
	gaya_dipilih.bg_color = Color(0.3, 0.55, 0.3)
	gaya_dipilih.set_corner_radius_all(4)
	for nama in DAFTAR_BAHAN:
		var b := Button.new()
		b.add_theme_stylebox_override("pressed", gaya_dipilih)
		b.add_theme_stylebox_override("hover_pressed", gaya_dipilih)
		b.text = nama
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 70)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(_on_bahan.bind(nama))
		%GridBahan.add_child(b)
		tombol_bahan[nama] = b
	_isi_poster()
	GameState.reset_game()
	_mulai_hari(1)


func _process(delta: float) -> void:
	if fase != Fase.INSPEKSI:
		return
	sisa_kesabaran -= delta
	%BarKesabaran.value = maxf(sisa_kesabaran, 0.0)
	if sisa_kesabaran <= 0.0:
		_on_kesabaran_habis()


# ---------------------------------------------------------------- Alur hari
func _mulai_hari(h: int) -> void:
	GameState.mulai_hari(h)
	antrean = GameState.pembeli_hari(h)
	indeks = 0
	statistik = {
		"uang_awal": GameState.uang,
		"lolos_awal": GameState.alomani_lolos,
		"tuduh_awal": GameState.salah_tuduh,
		"dilayani": 0,
		"dikalahkan": 0,
	}
	var teks := "HARI %d  —  %s\nOngkos derek terkumpul: %s / %s\n\nAturan baru hari ini:" % [
		h, GameState.format_tanggal(GameState.tanggal_hari(h)),
		GameState.rupiah(GameState.uang), GameState.rupiah(GameState.TARGET_DEREK)]
	for a in GameState.aturan_aktif(h):
		if int(a["aktif_mulai_hari"]) == h:
			teks += "\n• " + a["teks_aturan"]
	_kosongkan_pembeli()
	_tampilkan_papan(Fase.BRIEFING, teks)


func _tampilkan_pembeli() -> void:
	fase = Fase.INSPEKSI
	%Overlay.visible = false
	var p: Dictionary = antrean[indeks]
	%LabelNama.text = "Pembeli %d/%d: %s" % [indeks + 1, antrean.size(), p["nama"]]
	%LabelDialog.text = "\"%s\"" % p["dialog_pesanan"]
	var visual := "[sprite placeholder]\nWajah: %s\nBaju: %s\nAksesori: %s" % [
		p["wajah_id"], p["baju_id"], NAMA_AKSESORI.get(p["aksesori_id"], p["aksesori_id"])]
	if p["ciri_fisik_alomani"] == "mata_glitch":
		visual += "\n\n" + DESKRIPSI_CIRI["mata_glitch"]
	%LabelSprite.text = visual
	var teks_tangan := "Tangan menyodorkan KTP\n(klik untuk lihat)"
	if p["ciri_fisik_alomani"] == "jari_6":
		teks_tangan = "Tangan menyodorkan KTP — jarinya 6!\n(klik untuk lihat)"
	%TombolTangan.text = teks_tangan
	_isi_ktp(p)
	sisa_kesabaran = GameState.kesabaran_hari(GameState.hari)
	%BarKesabaran.max_value = sisa_kesabaran
	%BarKesabaran.value = sisa_kesabaran
	_kosongkan_piring()
	_perbarui_hud()


func _tampilkan_papan(f: Fase, teks: String) -> void:
	fase = f
	%PanelKTP.visible = false
	%PanelRulebook.visible = false
	%LabelPapan.text = teks
	%TombolLanjut.text = "Coba lagi hari ini" if f == Fase.GAME_OVER else "Lanjut >"
	%Overlay.visible = true
	_perbarui_hud()


# ---------------------------------------------------------------- Aksi pemain
func _on_bahan(nama: String) -> void:
	if fase != Fase.INSPEKSI:
		return
	if nama in piring:
		piring.erase(nama)
	elif piring.size() < 3:
		piring.append(nama)
	else:
		%LabelPiringInfo.text = "Piring penuh (3 bahan). Klik bahan lagi untuk batal."
	_perbarui_piring()


func _on_sajikan() -> void:
	if fase != Fase.INSPEKSI:
		return
	if piring.size() < 3:
		%LabelPiringInfo.text = "Pilih 3 bahan dulu."
		return
	var p: Dictionary = antrean[indeks]
	var teks := ""
	if GameState.is_alomani(p):
		GameState.alomani_lolos += 1
		teks = "Pesanan disajikan. %s makan dengan lahap... wajahnya sempat glitch sesaat?\n%s pergi tanpa membayar." % [p["nama"], p["nama"]]
	elif _bahan_benar(p["menu_dipesan"]):
		var harga := GameState.harga_menu(p["menu_dipesan"])
		GameState.uang += harga
		statistik["dilayani"] += 1
		teks = "%s disajikan dengan benar. %s puas! +%s" % [p["menu_dipesan"], p["nama"], GameState.rupiah(harga)]
	else:
		GameState.uang += GameState.BAYAR_SALAH_BAHAN
		statistik["dilayani"] += 1
		teks = "Bahannya salah! %s kecewa dan cuma membayar %s.\n(Resep %s ada di poster dinding.)" % [
			p["nama"], GameState.rupiah(GameState.BAYAR_SALAH_BAHAN), p["menu_dipesan"]]
	_tampilkan_papan(Fase.HASIL, teks)


func _on_sos() -> void:
	if fase != Fase.INSPEKSI:
		return
	var p: Dictionary = antrean[indeks]
	if GameState.is_alomani(p):
		_mulai_battle(p)
	else:
		GameState.salah_tuduh += 1
		GameState.uang -= GameState.DENDA_SALAH_TUDUH
		var dialog: String = p["dialog_salah_tuduh"] if p["dialog_salah_tuduh"] != "" else DIALOG_SALAH_TUDUH_DEFAULT
		_tampilkan_papan(Fase.HASIL, "\"%s\"\n\n%s pergi dengan kesal. Ganti rugi -%s" % [
			dialog, p["nama"], GameState.rupiah(GameState.DENDA_SALAH_TUDUH)])


func _on_kesabaran_habis() -> void:
	var p: Dictionary = antrean[indeks]
	if GameState.is_alomani(p):
		GameState.alomani_lolos += 1  # GDD: Alomani yang dibiarkan pergi = lolos
	_tampilkan_papan(Fase.HASIL, "%s kelamaan menunggu dan pergi. Rp0." % p["nama"])


func _mulai_battle(p: Dictionary) -> void:
	fase = Fase.BATTLE
	%PanelKTP.visible = false
	%PanelRulebook.visible = false
	battle_aktif = BattleScene.instantiate()
	battle_aktif.jeda = jeda_battle
	battle_aktif.siapkan(p)
	battle_aktif.selesai.connect(_on_battle_selesai.bind(p))
	add_child(battle_aktif)


func _on_battle_selesai(menang: bool, p: Dictionary) -> void:
	battle_aktif.queue_free()
	battle_aktif = null
	if menang:
		GameState.uang += GameState.BONUS_KALAHKAN
		statistik["dikalahkan"] += 1
		_tampilkan_papan(Fase.HASIL, "%s ternyata ALOMANI dan berhasil diusir pakai peralatan dapur!
Bonus rampasan +%s
HP tersisa: %d / %d" % [
			p["nama"], GameState.rupiah(GameState.BONUS_KALAHKAN), GameState.hp, GameState.HP_MAKS])
	else:
		_kosongkan_pembeli()
		_tampilkan_papan(Fase.GAME_OVER, "GAME OVER — Dimakan Alomani

Bang Jaka tumbang di Hari %d.
Hari ini diulang dari awal (uang & kesalahan kembali seperti pagi tadi)." % GameState.hari)


func _on_lanjut() -> void:
	match fase:
		Fase.BRIEFING:
			_tampilkan_pembeli()
		Fase.HASIL:
			indeks += 1
			if indeks < antrean.size():
				_tampilkan_pembeli()
			else:
				_tampilkan_laporan()
		Fase.LAPORAN:
			if GameState.hari < GameState.JUMLAH_HARI:
				_mulai_hari(GameState.hari + 1)
			else:
				_kosongkan_pembeli()
				_tampilkan_papan(Fase.ENDING, TEKS_ENDING[GameState.tentukan_ending()] + "\n\n(Tekan Lanjut untuk main lagi)")
		Fase.ENDING:
			GameState.reset_game()
			_mulai_hari(1)
		Fase.GAME_OVER:
			GameState.ulang_hari()
			_mulai_hari(GameState.hari)


func _tampilkan_laporan() -> void:
	_kosongkan_pembeli()
	_tampilkan_papan(Fase.LAPORAN, "LAPORAN AKHIR HARI %d\n\nUang hari ini: %s\nTotal vs ongkos derek: %s / %s\nPembeli dilayani: %d   •   Alomani dikalahkan: %d\nWarga melapor diusir paksa: %d\nLaporan kejadian aneh di sekitar lapak: %d" % [
		GameState.hari, GameState.rupiah(GameState.uang - int(statistik["uang_awal"])),
		GameState.rupiah(GameState.uang), GameState.rupiah(GameState.TARGET_DEREK),
		statistik["dilayani"], statistik["dikalahkan"],
		GameState.salah_tuduh - int(statistik["tuduh_awal"]),
		GameState.alomani_lolos - int(statistik["lolos_awal"])])


# ---------------------------------------------------------------- Helper
func _bahan_benar(nama_menu: String) -> bool:
	if not GameState.menu.has(nama_menu):
		return false
	var m: Dictionary = GameState.menu[nama_menu]
	var resep := [m["bahan_1"], m["bahan_2"], m["bahan_3"]]
	var pilihan := []
	pilihan.append_array(piring)
	resep.sort()
	pilihan.sort()
	return resep == pilihan


func _isi_ktp(p: Dictionary) -> void:
	var foto: String = p["wajah_id"] if p["ktp_foto_cocok"] == "ya" else _wajah_lain(p["wajah_id"])
	%LabelKTPFoto.text = "[FOTO]\n%s" % foto
	%LabelKTPData.text = "Nama       : %s\nTgl lahir  : %s\nKelurahan  : %s\nBerlaku    : SEUMUR HIDUP" % [
		p["ktp_nama"].to_upper(), p["ktp_tgl_lahir"], p["ktp_kelurahan"].to_upper()]
	var stempel: String = p["ktp_stempel_berlaku_sampai"]
	%LabelStempel.text = "[STEMPEL] IZIN KARANTINA berlaku s/d %s" % (
		GameState.format_tanggal(stempel) if stempel != "" else "-")


func _wajah_lain(wajah: String) -> String:
	var n := int(wajah.right(2))
	return "head_%02d" % ((n % 5) + 1)


func _isi_poster() -> void:
	var teks := ""
	for nama_menu in GameState.menu:
		var m: Dictionary = GameState.menu[nama_menu]
		teks += "%s — %s\n%s + %s + %s\n\n" % [
			nama_menu, GameState.rupiah(int(m["harga"])), m["bahan_1"], m["bahan_2"], m["bahan_3"]]
	%LabelPoster.text = teks.strip_edges()


func _toggle_ktp() -> void:
	if fase != Fase.INSPEKSI:
		return
	%PanelKTP.visible = not %PanelKTP.visible
	%PanelRulebook.visible = false


func _toggle_rulebook() -> void:
	if fase != Fase.INSPEKSI:
		return
	%PanelRulebook.visible = not %PanelRulebook.visible
	%PanelKTP.visible = false


func _kosongkan_piring() -> void:
	piring.clear()
	_perbarui_piring()


func _perbarui_piring() -> void:
	var slot := PackedStringArray()
	for i in 3:
		slot.append("[ %s ]" % (piring[i] if i < piring.size() else "-"))
	%LabelPiring.text = "  ".join(slot)
	if piring.size() < 3:
		%LabelPiringInfo.text = ""
	for nama in tombol_bahan:
		tombol_bahan[nama].set_pressed_no_signal(nama in piring)


func _kosongkan_pembeli() -> void:
	%LabelNama.text = ""
	%LabelDialog.text = ""
	%LabelSprite.text = ""
	%BarKesabaran.value = 0
	_kosongkan_piring()


func _perbarui_hud() -> void:
	var h := GameState.hari
	%LabelUang.text = "Uang: %s / %s" % [GameState.rupiah(GameState.uang), GameState.rupiah(GameState.TARGET_DEREK)]
	%LabelHP.text = "HP: %d / %d" % [GameState.hp, GameState.HP_MAKS]
	%LabelHari.text = "Hari %d / %d" % [h, GameState.JUMLAH_HARI]
	%LabelTanggal.text = "Kalender: %s" % GameState.format_tanggal(GameState.tanggal_hari(h))
	%LabelDebug.text = "[debug] lolos %d | salah tuduh %d" % [GameState.alomani_lolos, GameState.salah_tuduh]
	var teks_aturan := ""
	for a in GameState.aturan_aktif(h):
		teks_aturan += "%s. %s\n" % [a["aturan_no"], a["teks_aturan"]]
	%LabelRulebook.text = teks_aturan.strip_edges()
