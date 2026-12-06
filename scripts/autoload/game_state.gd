extends Node
## GameState — data global Dapur Alomani (autoload).
## Menyimpan uang, hitungan kesalahan, data CSV, dan logika ending sesuai GDD v7.

# --- Ekonomi & aturan (GDD v7) ---
const TARGET_DEREK := 400000
const BATAS_KESALAHAN := 3
const HP_MAKS := 40
const JUMLAH_HARI := 3
const BAYAR_SALAH_BAHAN := 10000
const BONUS_KALAHKAN := 30000
const DENDA_SALAH_TUDUH := 25000

# --- Battle (baseline GDD v7, di-balance Abdan) ---
const DMG_PUKUL := 8
const DMG_LEMPAR := 4
const HEAL_MAKANAN := 12
const STOK_MAKANAN_MAKS := 2
const HP_ALOMANI := {1: 20, 2: 22, 3: 24}
const SERANGAN_ALOMANI := {1: 5, 2: 6, 3: 6}

# --- State permainan ---
var hari := 1
var uang := 0
var alomani_lolos := 0
var salah_tuduh := 0
var hp := HP_MAKS
var stok_makanan := STOK_MAKANAN_MAKS

# --- Data dari res://data/*.csv ---
var pembeli: Array[Dictionary] = []
var rulebook: Array[Dictionary] = []
var info_hari := {}   # hari (int) -> baris hari.csv
var menu := {}        # nama menu -> baris menu.csv
var kelurahan := {}   # nama kelurahan -> "dalam" / "luar"

var _awal_hari := {}  # snapshot untuk Game Over "Coba Lagi Hari Ini"


func _ready() -> void:
	muat_data()
	reset_game()


# ---------------------------------------------------------------- Data
func muat_data() -> void:
	pembeli = load_csv("res://data/pembeli.csv")
	rulebook = load_csv("res://data/rulebook.csv")
	for r in load_csv("res://data/hari.csv"):
		info_hari[int(r["hari"])] = r
	for r in load_csv("res://data/menu.csv"):
		menu[r["menu"]] = r
	for r in load_csv("res://data/kelurahan.csv"):
		kelurahan[r["kelurahan"]] = r["zona"]


func load_csv(path: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Gagal membuka %s (cek Import As = Keep File)" % path)
		return rows
	var header := f.get_csv_line()
	while not f.eof_reached():
		var line := f.get_csv_line()
		if line.size() < header.size():
			continue  # baris kosong di akhir file
		var row := {}
		for i in header.size():
			row[header[i]] = line[i]
		rows.append(row)
	return rows


func pembeli_hari(h: int) -> Array[Dictionary]:
	var hasil: Array[Dictionary] = []
	for p in pembeli:
		if int(p["hari"]) == h:
			hasil.append(p)
	hasil.sort_custom(func(a, b): return int(a["urutan"]) < int(b["urutan"]))
	return hasil


func aturan_aktif(h: int) -> Array[Dictionary]:
	var hasil: Array[Dictionary] = []
	for a in rulebook:
		if int(a["aktif_mulai_hari"]) <= h:
			hasil.append(a)
	return hasil


func tanggal_hari(h: int) -> String:
	return info_hari[h]["tanggal_ingame"] if info_hari.has(h) else ""


func kesabaran_hari(h: int) -> float:
	return float(info_hari[h]["kesabaran_detik"]) if info_hari.has(h) else 30.0


func harga_menu(nama_menu: String) -> int:
	return int(menu[nama_menu]["harga"]) if menu.has(nama_menu) else 0


func hp_alomani(h: int) -> int:
	return HP_ALOMANI.get(h, 20)


func serangan_alomani(h: int) -> int:
	return SERANGAN_ALOMANI.get(h, 5)


func is_alomani(p: Dictionary) -> bool:
	return p["tipe"] == "alomani"


# ---------------------------------------------------------------- Alur hari
func reset_game() -> void:
	uang = 0
	alomani_lolos = 0
	salah_tuduh = 0
	mulai_hari(1)


func mulai_hari(h: int) -> void:
	hari = h
	hp = HP_MAKS
	stok_makanan = STOK_MAKANAN_MAKS
	_awal_hari = {"uang": uang, "lolos": alomani_lolos, "tuduh": salah_tuduh}


func ulang_hari() -> void:
	uang = _awal_hari["uang"]
	alomani_lolos = _awal_hari["lolos"]
	salah_tuduh = _awal_hari["tuduh"]
	hp = HP_MAKS
	stok_makanan = STOK_MAKANAN_MAKS


func total_kesalahan() -> int:
	return alomani_lolos + salah_tuduh


func tentukan_ending() -> String:
	if total_kesalahan() > BATAS_KESALAHAN:
		return "2A" if alomani_lolos >= salah_tuduh else "2B"  # seri -> 2A
	return "1" if uang >= TARGET_DEREK else "2C"


# ---------------------------------------------------------------- Aset karakter (Rakan)
## Karakter = base_0N (badan + warna kulit, pasangan head_0N) + baju (body_0X) + kepala (head_0N).
## Semua part sudah dinormalisasi ke frame yang sama (512x683), jadi tinggal ditumpuk.
func tekstur_karakter(nama: String) -> Texture2D:
	var path := "res://art/characters/%s.png" % nama
	return load(path) if ResourceLoader.exists(path) else null


func pasang_karakter(base: TextureRect, baju: TextureRect, kepala: TextureRect, p: Dictionary,
		aksesori: TextureRect = null) -> void:
	var no: String = str(p["wajah_id"]).right(2)  # head_03 -> "03"
	base.texture = tekstur_karakter("base_" + no)
	baju.texture = tekstur_karakter(p["baju_id"])
	kepala.texture = tekstur_karakter(p["wajah_id"])
	if aksesori:
		# acc_01 topi, acc_02 kacamata hitam, acc_03 kalung (sudah dipaskan per kepala). acc_04 belum ada aset.
		var acc: String = p.get("aksesori_id", "none")
		aksesori.texture = null if acc == "none" else tekstur_karakter("%s_h%s" % [acc, no])


# ---------------------------------------------------------------- Format teks
func rupiah(n: int) -> String:
	var s := str(absi(n))
	var hasil := ""
	while s.length() > 3:
		hasil = "." + s.substr(s.length() - 3) + hasil
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + "Rp" + s + hasil


func format_tanggal(iso: String) -> String:
	var p := iso.split("-")
	return "%s-%s-%s" % [p[2], p[1], p[0]] if p.size() == 3 else iso
