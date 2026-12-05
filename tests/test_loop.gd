extends Node
## Tes otomatis layar food truck: memainkan 3 hari dengan beberapa strategi lalu cek ending & uang.
## Jalankan: buka tests/test_loop.tscn lalu F6 (atau: godot --headless --path . res://tests/test_loop.tscn)

const InspeksiScene := preload("res://scenes/inspeksi.tscn")

var gagal := 0


func _ready() -> void:
	var alomani_sos := func(p): return "sos" if p["tipe"] == "alomani" else "racik"
	# Sempurna: 380rb jualan + 240rb bonus = 620rb -> Ending 1
	await _main("sempurna", alomani_sos, "1", 620000)
	# Layani semua dengan resep benar -> 8 Alomani lolos -> 2A
	await _main("racik_semua", func(_p): return "racik", "2A", 380000)
	# SOS semua -> 10 salah tuduh (-250rb) + 8 Alomani (+240rb) -> 2B
	await _main("sos_semua", func(_p): return "sos", "2B", -10000)
	# Identifikasi sempurna tapi SEMUA bahan salah -> 10 x 10rb + 240rb = 340rb -> 2C
	await _main("bahan_salah", func(p): return "sos" if p["tipe"] == "alomani" else "salah", "2C", 340000)
	# Semua dibiarkan sampai kesabaran habis -> 8 Alomani lolos, uang 0 -> 2A
	await _main("diamkan", func(_p): return "diam", "2A", 0)
	# 3 salah tuduh, sisanya benar -> 430rb -> Ending 1 (target Rp400rb, spesifikasi final Abdan)
	var dituduh := {"H1-01": true, "H2-01": true, "H3-01": true}
	await _main("tuduh_3", func(p): return "sos" if p["tipe"] == "alomani" or dituduh.has(p["id"]) else "racik", "1", 430000)
	# Game Over di battle pertama (HP dibuat 1) -> Hari 1 diulang -> tetap bisa Ending 1 Rp620rb
	await _main("game_over_lalu_ulang", alomani_sos, "1", 620000, true)
	print("RINGKASAN TES: %s" % ("SEMUA LULUS" if gagal == 0 else "%d GAGAL" % gagal))
	get_tree().quit(gagal)


func _main(nama: String, strategi: Callable, ending_harapan: String, uang_harapan: int, paksa_kalah := false) -> void:
	var s := InspeksiScene.instantiate()
	s.jeda_battle = 0.0
	var sudah_kalah := false
	var jumlah_battle := 0
	add_child(s)
	await get_tree().process_frame
	var langkah := 0
	while s.fase != s.Fase.ENDING and langkah < 500:
		langkah += 1
		if s.fase == s.Fase.BATTLE:
			var b = s.battle_aktif
			if paksa_kalah and not sudah_kalah:
				sudah_kalah = true
				GameState.hp = 1
				b.get_node("%TombolLempar").pressed.emit()
			else:
				b.get_node("%TombolPukul").pressed.emit()
			continue
		if s.fase == s.Fase.GAME_OVER:
			print("   (game over: \"%s\", hari %d diulang)" % [s.get_node("%LabelJudulAkhir").text, GameState.hari])
			s.get_node("%TombolAkhirUtama").pressed.emit()
			continue
		if s.fase == s.Fase.INSPEKSI:
			var p: Dictionary = s.antrean[s.indeks]
			match strategi.call(p):
				"sos":
					s.get_node("%TombolSOS").pressed.emit()
				"diam":
					s._process(999.0)
				_:
					var resep := ["Nasi", "Mie", "Telur"]  # untuk menu ANEH: sembarang
					if GameState.menu.has(p["menu_dipesan"]):
						var m: Dictionary = GameState.menu[p["menu_dipesan"]]
						resep = [m["bahan_3"], m["bahan_1"], m["bahan_2"]]  # urutan acak tetap benar
					if strategi.call(p) == "salah":
						resep = ["Sambal", "Kecap", "Mie"] if p["menu_dipesan"] != "Mie Ayam" else ["Nasi", "Telur", "Sambal"]
					for b in resep:
						s.tombol_bahan[b].pressed.emit()
					s.get_node("%TombolSajikan").pressed.emit()
		else:
			s.get_node("%TombolLanjut").pressed.emit()
	var ending := GameState.tentukan_ending()
	var ok := ending == ending_harapan and GameState.uang == uang_harapan
	print("[%s] %s ending=%s uang=%s lolos=%d tuduh=%d | layar: %s" % [
		"LULUS" if ok else "GAGAL", nama, ending, GameState.rupiah(GameState.uang),
		GameState.alomani_lolos, GameState.salah_tuduh, s.get_node("%LabelJudulAkhir").text])
	if not ok:
		gagal += 1
	s.queue_free()
	await get_tree().process_frame
