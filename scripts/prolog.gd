extends Control
## Prolog — 2 panel gambar + narasi (teks Abdan). SKIP >> langsung ke jualan.
## Kalau gambar panel tidak ada -> fallback layar hitam + 1 narasi panjang.

const PANEL := [
	{
		"gambar": "res://art/prolog/prolog_1.png",
		"teks": "Malam makin larut saat Bang Jaka tancap gas bawa food truck-nya nyari lapak baru. Saking ngantuknya, dia nggak sadar baru aja ngelewatin plang besar: 'AWAS ZONA KARANTINA WABAH ALOMANI'.",
	},
	{
		"gambar": "res://art/prolog/prolog_2.png",
		"teks": "BREBET... DUAR! Mesin tiba-tiba mati total dan ngebul di tengah jalan sepi; bengkel pada tutup dan tarif derek darurat masuk zona merah dipatok Rp400.000, bikin Bang Jaka terpaksa buka lapak di tempat selama 3 malam demi cari ongkos pulang.",
	},
]
const TEKS_FALLBACK := "Malam ini Bang Jaka nggak sadar nyetir ngelewatin plang peringatan Zona Karantina Wabah Alomani, sampai tiba-tiba mesin food truck-nya brebet dan mogok mengebul di tengah jalan. Karena bengkel tutup dan tarif derek darurat masuk zona merah dipatok Rp400.000, dia terpaksa buka lapak di tempat selama 3 malam demi ngumpulin ongkos derek—sambil waspada sama 'pembeli' yang gelagatnya nggak wajar."

var slide: Array = []
var indeks := 0


func _ready() -> void:
	for p in PANEL:
		if ResourceLoader.exists(p["gambar"]):
			slide.append({"gambar": load(p["gambar"]), "teks": p["teks"]})
	if slide.size() < PANEL.size():
		slide = [{"gambar": null, "teks": TEKS_FALLBACK}]  # fallback layar hitam
	%TombolSkip.pressed.connect(_mulai_jualan)
	%TombolLanjut.pressed.connect(_lanjut)
	Audio.putar_bgm("ambien")
	_tampilkan()


func _tampilkan() -> void:
	var s: Dictionary = slide[indeks]
	%Gambar.texture = s["gambar"]
	%LabelNarasi.text = s["teks"]
	%LabelNarasi.visible_ratio = 0.0
	%TombolLanjut.text = "MULAI JUALAN" if indeks == slide.size() - 1 else "LANJUT >"
	%Gambar.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(%Gambar, "modulate:a", 1.0, 0.8)
	tw.tween_property(%LabelNarasi, "visible_ratio", 1.0, 2.5)
	if indeks == slide.size() - 1:
		Audio.putar_sfx("mesin")  # mesin brebet & mogok
	if indeks == slide.size() - 1 and slide.size() > 1:
		# Panel 2: mesin meledak -> sedikit getar layar
		var asal: Vector2 = %Gambar.position
		var getar := create_tween()
		for i in 6:
			getar.tween_property(%Gambar, "position", asal + Vector2(randf_range(-8, 8), randf_range(-6, 6)), 0.05)
		getar.tween_property(%Gambar, "position", asal, 0.05)


func _lanjut() -> void:
	if %LabelNarasi.visible_ratio < 1.0:
		%LabelNarasi.visible_ratio = 1.0  # klik pertama: tampilkan teks penuh
		return
	indeks += 1
	if indeks >= slide.size():
		_mulai_jualan()
	else:
		_tampilkan()


func _mulai_jualan() -> void:
	get_tree().change_scene_to_file("res://scenes/inspeksi.tscn")
