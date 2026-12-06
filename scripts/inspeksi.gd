extends Control
## Layar food truck — Dapur Alomani. Layout & aset mengikuti "contoh layout" Rakan + GDD.
## Alur: Briefing hari -> tiap pembeli: inspeksi -> (SOS) atau (pilih 3 bahan -> SAJIKAN)
##       -> hasil -> ... -> Laporan Akhir Hari -> hari berikutnya -> Ending.
## SOS ke Alomani membuka scene battle (scenes/battle.tscn).

enum Fase { BRIEFING, INSPEKSI, HASIL, LAPORAN, ENDING, BATTLE, GAME_OVER }

const BattleScene := preload("res://scenes/battle.tscn")

const DEBUG := false  # true = tampilkan hitungan kesalahan (untuk testing). WAJIB false saat submit!

const DAFTAR_BAHAN := ["Nasi", "Mie", "Telur", "Ayam", "Kecap", "Sambal"]
## Wajan di atas kompor (aset Rakan): kosong, sedang masak mie, sedang masak nasi.
const WAJAN := {
	"kosong": preload("res://art/ui/wajan_kosong.png"),
	"mie": preload("res://art/ui/wajan_mie.png"),
	"nasi": preload("res://art/ui/wajan_nasi.png"),
}
const IKON_BAHAN := {
	"Nasi": preload("res://art/prop/nasi.png"), "Mie": preload("res://art/prop/mie.png"),
	"Telur": preload("res://art/prop/telur.png"), "Ayam": preload("res://art/prop/ayam.png"),
	"Kecap": preload("res://art/prop/kecap.png"), "Sambal": preload("res://art/prop/sambal.png"),
}
## Ciri fisik yang belum punya sprite -> sementara dijelaskan lewat teks (KTP) / efek glitch.
const TEKS_TANGAN := {
	"jari_6": "Tangan yang menyodorkan KTP ini... jarinya ada ENAM.",
	"kulit_biru": "Tangan yang menyodorkan KTP ini kulitnya kebiruan.",
}
const TEKS_TANGAN_NORMAL := "Tangan yang menyodorkan KTP terlihat normal."
const DIALOG_SALAH_TUDUH_DEFAULT := "Woi apaan dah?! Gua warga sini asli, Bang!"

## Teks ending & game over dari dokumen Abdan.
const ENDING := {
	"1": {"judul": "LOLOS DARI ZONA KARANTINA!", "gambar": "res://art/endings/ending_1.png",
		"teks": "Ongkos Rp400.000 lunas terbayar dan lapak aman dari kekacauan! Mobil derek datang menarik food truck Bang Jaka keluar dari zona merah tepat sebelum lockdown penuh. Dengan sisa tabungan hasil jualan krisis, Bang Jaka siap buka warung baru yang jauh lebih besar di luar zona."},
	"2A": {"judul": "BANGKRUT DISERBU ALOMANI!", "gambar": "res://art/endings/ending_2a.png",
		"teks": "Terlalu banyak Alomani yang lolos mencicipi masakan enak Bang Jaka. Di akhir malam ketiga, puluhan Alomani mengepung food truck menuntut jatah 'nasi goreng baterai' gratis tiap malam. Modal ludes, mobil dikuasai, Bang Jaka cuma bisa pasrah jadi koki pribadi mereka."},
	"2B": {"judul": "LAPAK DISEGEL POLISI!", "gambar": "res://art/endings/ending_2b.png",
		"teks": "Gara-gara terlalu panik dan keseringan ngusir warga asli pakai tombol SOS, laporan pengaduan menumpuk di pos keamanan. Polisi datang menggerebek dan menyegel paksa food truck Bang Jaka atas tuduhan meresahkan warga zona karantina."},
	"2C": {"judul": "TERJEBAK LOCKDOWN PENUH!", "gambar": "res://art/endings/ending_2c.png",
		"teks": "Lapak memang aman dari serbuan Alomani maupun razia polisi, tapi uang di laci belum cukup buat bayar tarif derek darurat Rp400.000. Gerbang karantina resmi ditutup total—Bang Jaka dan food truck mogoknya terjebak di dalam zona entah sampai kapan."},
}
const GAME_OVER := {"judul": "JADI SANTAPAN ALOMANI...",
	"teks": "Wajan di tangan terlepas, tenaga habis. Alomani yang menyamar itu ternyata jauh lebih buas dari dugaan. Malam ini, bukan nasi goreng yang disajikan—melainkan Bang Jaka sendiri."}

var fase: Fase = Fase.BRIEFING
var antrean: Array[Dictionary] = []
var indeks := 0
var statistik := {}
var piring: Array[String] = []
var sisa_kesabaran := 0.0
var tombol_bahan := {}  # nama bahan -> TextureButton (prop di konter)
var jeda_battle := 0.8  # tes otomatis mengisi 0
var battle_aktif: Node = null
var _tween_ktp: Tween


func _ready() -> void:
	%TombolSOS.pressed.connect(_on_sos)
	%TombolSajikan.pressed.connect(_on_sajikan)
	%TombolLanjut.pressed.connect(_on_lanjut)
	%TombolKTP.pressed.connect(_toggle_ktp)
	%TombolTutupKTP.pressed.connect(_toggle_ktp)
	%TombolRulebook.pressed.connect(_toggle_rulebook)
	%TombolTutupRulebook.pressed.connect(_toggle_rulebook)
	%TombolAkhirUtama.pressed.connect(_on_akhir_utama)
	%TombolAkhirMenu.pressed.connect(_on_akhir_menu)
	%LabelDebug.visible = DEBUG
	for nama in DAFTAR_BAHAN:
		var b: TextureButton = get_node("%Bahan" + nama)
		b.pressed.connect(_on_bahan.bind(nama))
		b.mouse_entered.connect(_sorot_bahan.bind(nama, true))
		b.mouse_exited.connect(_sorot_bahan.bind(nama, false))
		tombol_bahan[nama] = b
	for i in 3:
		var s: Button = get_node("%%Slot%d" % (i + 1))
		s.pressed.connect(_on_slot.bind(i))
	_isi_poster()
	Audio.putar_bgm("inspeksi")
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
	var teks := "MALAM KE-%d  —  %s\nOngkos derek terkumpul: %s / %s\n\nAturan baru hari ini:" % [
		h, GameState.format_tanggal(GameState.tanggal_hari(h)),
		GameState.rupiah(GameState.uang), GameState.rupiah(GameState.TARGET_DEREK)]
	for a in GameState.aturan_aktif(h):
		if int(a["aktif_mulai_hari"]) == h:
			teks += "\n• " + a["teks_aturan"]
	teks += "\n\n(Rulebook di kiri bawah berisi semua aturan yang berlaku.)"
	_kosongkan_pembeli()
	_tampilkan_papan(Fase.BRIEFING, teks)


func _tampilkan_pembeli() -> void:
	fase = Fase.INSPEKSI
	%Overlay.visible = false
	var p: Dictionary = antrean[indeks]
	%LabelNama.text = "Pembeli %d/%d — %s" % [indeks + 1, antrean.size(), p["nama"]]
	%LabelDialog.text = "\"%s\"" % p["dialog_pesanan"]
	GameState.pasang_karakter(%KarBase, %KarBaju, %KarKepala, p, %KarAksesori)
	(%KarKepala.material as ShaderMaterial).set_shader_parameter(
		"kekuatan", 1.0 if p["ciri_fisik_alomani"] == "mata_glitch" else 0.0)
	_animasi_masuk()
	%LabelTangan.text = TEKS_TANGAN.get(p["ciri_fisik_alomani"], TEKS_TANGAN_NORMAL)
	_isi_ktp(p)
	sisa_kesabaran = GameState.kesabaran_hari(GameState.hari)
	%BarKesabaran.max_value = sisa_kesabaran
	%BarKesabaran.value = sisa_kesabaran
	_kosongkan_piring()
	_perbarui_hud()
	Audio.putar_sfx("pelanggan")


func _animasi_masuk() -> void:
	%Karakter.visible = true
	%Bubble.visible = true
	%TombolKTP.visible = true
	%CapKTP.visible = true
	%Karakter.modulate.a = 0.0
	%Karakter.position.x = -60.0
	var tw := create_tween().set_parallel()
	tw.tween_property(%Karakter, "modulate:a", 1.0, 0.4)
	tw.tween_property(%Karakter, "position:x", -5.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# KTP di rak berkedip pelan supaya pemain sadar bisa diklik
	if _tween_ktp:
		_tween_ktp.kill()
	_tween_ktp = create_tween().set_loops()
	_tween_ktp.tween_property(%TombolKTP, "modulate", Color(1.5, 1.4, 1.0), 0.6)
	_tween_ktp.tween_property(%TombolKTP, "modulate", Color.WHITE, 0.6)


func _tampilkan_papan(f: Fase, teks: String) -> void:
	fase = f
	%PanelKTP.visible = false
	%PanelRulebook.visible = false
	%LabelPapan.text = teks
	%TombolLanjut.text = "MULAI JUALAN" if f == Fase.BRIEFING else "Lanjut >"
	# Ukuran papan menyesuaikan isi: hasil per pembeli = papan kecil, briefing/laporan = papan sedang.
	# (Papan di-anchor ke tengah layar; kalau teks lebih panjang, papan otomatis melebar ke atas & bawah.)
	var ukuran := Vector2(640, 300) if f == Fase.HASIL else Vector2(720, 440)
	%Papan.offset_left = -ukuran.x / 2.0
	%Papan.offset_right = ukuran.x / 2.0
	%Papan.offset_top = -ukuran.y / 2.0
	%Papan.offset_bottom = ukuran.y / 2.0
	%Overlay.visible = true
	_perbarui_hud()


func _tampilkan_layar_akhir(f: Fase) -> void:
	fase = f
	_kosongkan_pembeli()
	%Overlay.visible = false
	%PanelKTP.visible = false
	%PanelRulebook.visible = false
	if f == Fase.GAME_OVER:
		%LatarAkhir.color = Color(0.25, 0.02, 0.02)
		%GambarAkhir.texture = null  # belum ada ilustrasi Game Over
		%LabelJudulAkhir.text = GAME_OVER["judul"]
		%LabelTeksAkhir.text = GAME_OVER["teks"]
		%LabelStatAkhir.text = "Bang Jaka tumbang di Malam ke-%d.\nUang & kesalahan kembali seperti awal malam ini." % GameState.hari
		%TombolAkhirUtama.text = "COBA LAGI HARI INI"
	else:
		var e: Dictionary = ENDING[GameState.tentukan_ending()]
		%LatarAkhir.color = Color(0.06, 0.05, 0.05)
		%GambarAkhir.texture = load(e["gambar"]) if ResourceLoader.exists(e["gambar"]) else null
		%LabelJudulAkhir.text = e["judul"]
		%LabelTeksAkhir.text = e["teks"]
		%LabelStatAkhir.text = "Total Uang: %s / %s\nAlomani Lolos: %d  |  Warga Salah Tuduh: %d" % [
			GameState.rupiah(GameState.uang), GameState.rupiah(GameState.TARGET_DEREK),
			GameState.alomani_lolos, GameState.salah_tuduh]
		%TombolAkhirUtama.text = "MAIN LAGI"
	Audio.putar_bgm("ambien")
	%LayarAkhir.visible = true
	%LayarAkhir.modulate.a = 0.0
	create_tween().tween_property(%LayarAkhir, "modulate:a", 1.0, 0.6)


# ---------------------------------------------------------------- Aksi pemain
func _on_bahan(nama: String) -> void:
	if fase != Fase.INSPEKSI:
		return
	if nama in piring:
		piring.erase(nama)
	elif piring.size() < 3:
		piring.append(nama)
	else:
		%LabelPiringInfo.text = "Wajan penuh (maks 3 bahan)"
		return
	_perbarui_piring()


func _on_slot(i: int) -> void:
	if fase != Fase.INSPEKSI or i >= piring.size():
		return
	piring.remove_at(i)
	_perbarui_piring()


func _on_sajikan() -> void:
	if fase != Fase.INSPEKSI:
		return
	if piring.size() < 3:
		%LabelPiringInfo.text = "Pilih 3 bahan dulu."
		return
	Audio.putar_sfx("sizzle")
	var p: Dictionary = antrean[indeks]
	var teks := ""
	if GameState.is_alomani(p):
		GameState.alomani_lolos += 1
		teks = "Pesanan disajikan. %s makan dengan lahap... wajahnya sempat glitch sesaat?\n%s pergi tanpa membayar." % [p["nama"], p["nama"]]
	elif _bahan_benar(p["menu_dipesan"]):
		var harga := GameState.harga_menu(p["menu_dipesan"])
		GameState.uang += harga
		statistik["dilayani"] += 1
		Audio.putar_sfx("koin")
		teks = "%s disajikan dengan benar. %s puas! +%s" % [p["menu_dipesan"], p["nama"], GameState.rupiah(harga)]
	else:
		GameState.uang += GameState.BAYAR_SALAH_BAHAN
		statistik["dilayani"] += 1
		teks = "Bahannya salah! %s kecewa dan cuma membayar %s.\n(Resep %s ada di papan menu kanan.)" % [
			p["nama"], GameState.rupiah(GameState.BAYAR_SALAH_BAHAN), p["menu_dipesan"]]
	_tampilkan_papan(Fase.HASIL, teks)


func _on_sos() -> void:
	if fase != Fase.INSPEKSI:
		return
	var p: Dictionary = antrean[indeks]
	Audio.putar_sfx("sos")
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
	Audio.putar_bgm("inspeksi")
	if menang:
		GameState.uang += GameState.BONUS_KALAHKAN
		statistik["dikalahkan"] += 1
		Audio.putar_sfx("koin")
		_tampilkan_papan(Fase.HASIL, "%s ternyata ALOMANI dan berhasil diusir pakai peralatan dapur!\nBonus rampasan +%s\nHP tersisa: %d / %d" % [
			p["nama"], GameState.rupiah(GameState.BONUS_KALAHKAN), GameState.hp, GameState.HP_MAKS])
	else:
		_tampilkan_layar_akhir(Fase.GAME_OVER)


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
				_tampilkan_layar_akhir(Fase.ENDING)


func _on_akhir_utama() -> void:
	%LayarAkhir.visible = false
	Audio.putar_bgm("inspeksi")
	if fase == Fase.GAME_OVER:
		GameState.ulang_hari()
		_mulai_hari(GameState.hari)
	else:
		GameState.reset_game()
		_mulai_hari(1)


func _on_akhir_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _tampilkan_laporan() -> void:
	_kosongkan_pembeli()
	Audio.putar_sfx("bel")
	_tampilkan_papan(Fase.LAPORAN, "LAPORAN AKHIR MALAM KE-%d\n\nUang malam ini: %s\nTotal vs ongkos derek: %s / %s\nPembeli dilayani: %d   •   Alomani dikalahkan: %d\nWarga melapor diusir paksa: %d\nLaporan kejadian aneh di sekitar lapak: %d" % [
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
	%FotoKTP.texture = GameState.tekstur_karakter("foto_" + foto.right(2))
	%LabelKTPNama.text = p["ktp_nama"].to_upper()
	%LabelKTPData.text = "Tgl Lahir :\n%s\n\nKelurahan :\n%s\n\nBerlaku : SEUMUR HIDUP" % [
		p["ktp_tgl_lahir"], p["ktp_kelurahan"].to_upper()]
	var stempel: String = p["ktp_stempel_berlaku_sampai"]
	%Stempel.visible = stempel != ""
	%LabelStempel.text = "s/d %s" % GameState.format_tanggal(stempel)


func _wajah_lain(_wajah: String) -> String:
	return "head_06"  # wajah ke-6 tidak dipakai pembeli mana pun -> pasti beda dari wajah asli


func _isi_poster() -> void:
	var teks := "~ MENU ~\n\n"
	for nama_menu in GameState.menu:
		var m: Dictionary = GameState.menu[nama_menu]
		teks += "%s  %s\n%s + %s + %s\n\n" % [
			nama_menu.to_upper(), GameState.rupiah(int(m["harga"])), m["bahan_1"], m["bahan_2"], m["bahan_3"]]
	%LabelPoster.text = teks.strip_edges()


func _toggle_ktp() -> void:
	if fase != Fase.INSPEKSI:
		return
	%PanelKTP.visible = not %PanelKTP.visible
	%PanelRulebook.visible = false
	if %PanelKTP.visible:
		Audio.putar_sfx("kertas")


func _toggle_rulebook() -> void:
	if fase != Fase.INSPEKSI:
		return
	%PanelRulebook.visible = not %PanelRulebook.visible
	%PanelKTP.visible = false
	if %PanelRulebook.visible:
		Audio.putar_sfx("kertas")


func _sorot_bahan(nama: String, masuk: bool) -> void:
	var b: TextureButton = tombol_bahan[nama]
	if nama in piring:
		b.modulate = Color(0.45, 0.45, 0.45)  # sudah masuk wajan
	else:
		b.modulate = Color(1.25, 1.2, 1.05) if masuk and fase == Fase.INSPEKSI else Color.WHITE


func _kosongkan_piring() -> void:
	piring.clear()
	_perbarui_piring()


func _perbarui_piring() -> void:
	for i in 3:
		var s: Button = get_node("%%Slot%d" % (i + 1))
		if i < piring.size():
			s.icon = IKON_BAHAN[piring[i]]
			s.text = piring[i]
		else:
			s.icon = null
			s.text = "-"
	%LabelPiringInfo.text = "" if piring.size() < 3 else "Siap disajikan!"
	if "Mie" in piring:
		%GambarWajan.texture = WAJAN["mie"]
	elif "Nasi" in piring:
		%GambarWajan.texture = WAJAN["nasi"]
	else:
		%GambarWajan.texture = WAJAN["kosong"]
	for nama in tombol_bahan:
		_sorot_bahan(nama, false)


func _kosongkan_pembeli() -> void:
	%Karakter.visible = false
	%Bubble.visible = false
	%TombolKTP.visible = false
	%CapKTP.visible = false
	if _tween_ktp:
		_tween_ktp.kill()
	%TombolKTP.modulate = Color.WHITE
	%LabelNama.text = ""
	%LabelDialog.text = ""
	%BarKesabaran.value = 0
	_kosongkan_piring()


func _perbarui_hud() -> void:
	var h := GameState.hari
	%LabelUang.text = "%s\n/ %s" % [GameState.rupiah(GameState.uang), GameState.rupiah(GameState.TARGET_DEREK)]
	%LabelHP.text = "HP %d / %d" % [GameState.hp, GameState.HP_MAKS]
	%LabelHari.text = "MALAM %d / %d" % [h, GameState.JUMLAH_HARI]
	%LabelTanggal.text = "Kalender: %s" % GameState.format_tanggal(GameState.tanggal_hari(h))
	%LabelDebug.text = "[debug] lolos %d | salah tuduh %d" % [GameState.alomani_lolos, GameState.salah_tuduh]
	# Buku rulebook: 2 aturan pertama di halaman kiri, sisanya di halaman kanan
	var kiri := ""
	var kanan := ""
	var aturan := GameState.aturan_aktif(h)
	for k in aturan.size():
		var a: Dictionary = aturan[k]
		var baris := "%s. %s\n\n" % [a["aturan_no"], a["teks_aturan"]]
		if k < 2:
			kiri += baris
		else:
			kanan += baris
	%LabelRulebook.text = kiri.strip_edges()
	%LabelRulebook2.text = kanan.strip_edges()
