extends Node

const TARGET_TABUNGAN := 150000
const BATAS_KESALAHAN := 3
const HP_MAKS := 40

var hari := 1
var uang := 0
var alomani_lolos := 0
var salah_tuduh := 0
var hp := HP_MAKS

var _awal_hari := {}  # snapshot untuk Game Over "Coba Lagi Hari Ini"

func reset_game() -> void:
	hari = 1
	uang = 0
	alomani_lolos = 0
	salah_tuduh = 0
	mulai_hari(1)

func mulai_hari(h: int) -> void:
	hari = h
	hp = HP_MAKS
	_awal_hari = {"uang": uang, "lolos": alomani_lolos, "tuduh": salah_tuduh}

func ulang_hari() -> void:
	uang = _awal_hari["uang"]
	alomani_lolos = _awal_hari["lolos"]
	salah_tuduh = _awal_hari["tuduh"]
	hp = HP_MAKS

func total_kesalahan() -> int:
	return alomani_lolos + salah_tuduh

func tentukan_ending() -> String:
	if total_kesalahan() > BATAS_KESALAHAN:
		return "2A" if alomani_lolos >= salah_tuduh else "2B"  # seri -> 2A
	return "1" if uang >= TARGET_TABUNGAN else "2C"
