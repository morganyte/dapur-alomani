extends Control
## Settings — hanya volume BGM & SFX (slider 0–100). Disimpan otomatis saat ditutup.


func _ready() -> void:
	%SliderBGM.value = Audio.volume_bgm
	%SliderSFX.value = Audio.volume_sfx
	_perbarui_label()
	%SliderBGM.value_changed.connect(func(v): Audio.set_volume("BGM", v); _perbarui_label())
	%SliderSFX.value_changed.connect(_on_sfx)
	%TombolKembali.pressed.connect(_tutup)


func _on_sfx(v: float) -> void:
	Audio.set_volume("SFX", v)
	_perbarui_label()
	Audio.putar_sfx("bel")  # contoh bunyi supaya kerasa volumenya


func _perbarui_label() -> void:
	%LabelNilaiBGM.text = "%d%%" % int(%SliderBGM.value)
	%LabelNilaiSFX.text = "%d%%" % int(%SliderSFX.value)


func _tutup() -> void:
	Audio.simpan_pengaturan()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_tutup()
