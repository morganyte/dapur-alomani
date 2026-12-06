extends Node
## Ambil screenshot semua layar (untuk cek visual / bahan video & halaman itch.io).
## Jalankan dengan renderer (bukan headless), hasil di folder user://

func _ready() -> void:
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await _shot("user://s1_menu.png")
	menu.get_node("%TombolSettings").pressed.emit()
	await _shot("user://s2_settings.png")
	menu.queue_free()
	var prolog: Node = load("res://scenes/prolog.tscn").instantiate()
	add_child(prolog)
	await _shot("user://s3_prolog1.png", 90)
	prolog.get_node("%TombolLanjut").pressed.emit()
	prolog.get_node("%TombolLanjut").pressed.emit()
	await _shot("user://s4_prolog2.png", 90)
	prolog.queue_free()

	var s: Node = load("res://scenes/inspeksi.tscn").instantiate()
	s.jeda_battle = 0.0
	add_child(s)
	await _shot("user://s5_briefing.png")
	s.get_node("%TombolLanjut").pressed.emit()   # pembeli 1
	s.tombol_bahan["Nasi"].pressed.emit()
	s.tombol_bahan["Telur"].pressed.emit()
	await _shot("user://s6_pembeli.png")
	s.get_node("%TombolKTP").pressed.emit()
	await _shot("user://s7_ktp.png")
	s.get_node("%TombolKTP").pressed.emit()
	s.get_node("%TombolRulebook").pressed.emit()
	await _shot("user://s8_rulebook.png")
	s.get_node("%TombolRulebook").pressed.emit()
	s.tombol_bahan["Kecap"].pressed.emit()
	s.get_node("%TombolSajikan").pressed.emit()
	s.get_node("%TombolLanjut").pressed.emit()   # pembeli 2 (Alomani)
	s.get_node("%TombolSOS").pressed.emit()
	await get_tree().process_frame
	s.battle_aktif.get_node("%TombolLempar").pressed.emit()
	await _shot("user://s9_battle.png")
	s.battle_aktif.queue_free()
	# lompat ke Ending
	GameState.uang = 430000
	s._tampilkan_layar_akhir(s.Fase.ENDING)
	await _shot("user://s10_ending.png", 60)
	var bt: Node = load("res://scenes/battle.tscn").instantiate()
	bt.jeda = 0.0
	GameState.hari = 2
	bt.siapkan(GameState.pembeli_hari(2)[1])  # Mas Amba (head_03) -> Ambacong
	add_child(bt)
	await _shot("user://s11_ambacong.png")
	get_tree().quit()


func _shot(path: String, frame := 30) -> void:
	for i in frame:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
