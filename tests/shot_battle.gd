extends Node
## Screenshot animasi serangan battle (wajan, sambal, nasi) — untuk cek visual / bahan video.
## Jalankan dengan renderer (bukan headless), hasil di folder user://

func _ready() -> void:
	GameState.reset_game()
	GameState.mulai_hari(2)
	var bt: Node = load("res://scenes/battle.tscn").instantiate()
	bt.siapkan(GameState.pembeli_hari(2)[1])
	add_child(bt)
	await _tunggu(20)
	bt.get_node("%TombolPukul").pressed.emit()
	await _shot("user://b1_pukul.png", 16)
	await _tunggu(150)
	bt.get_node("%TombolLempar").pressed.emit()
	await _shot("user://b2_lempar.png", 18)
	await _tunggu(150)
	bt.get_node("%TombolSembuh").pressed.emit()
	await _shot("user://b3_sembuh.png", 14)
	await _tunggu(120)
	await _shot("user://b4_tombol.png", 1)
	get_tree().quit()


func _tunggu(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(path: String, frame := 30) -> void:
	await _tunggu(frame)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
