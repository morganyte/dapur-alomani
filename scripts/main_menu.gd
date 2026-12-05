extends Control
## Main Menu — PLAY / SETTINGS / QUIT.

const SettingsScene := preload("res://scenes/settings.tscn")


func _ready() -> void:
	%TombolPlay.pressed.connect(_on_play)
	%TombolSettings.pressed.connect(_on_settings)
	%TombolQuit.pressed.connect(_on_quit)
	# Di browser (itch.io) tombol Quit tidak bisa menutup tab, jadi disembunyikan.
	%TombolQuit.visible = not OS.has_feature("web")
	Audio.putar_bgm("ambien")
	%TombolPlay.grab_focus()


func _on_play() -> void:
	GameState.reset_game()
	get_tree().change_scene_to_file("res://scenes/prolog.tscn")


func _on_settings() -> void:
	var s := SettingsScene.instantiate()
	add_child(s)


func _on_quit() -> void:
	get_tree().quit()
