# 🍳 Dapur Alomani — *Midnight Diner: Anomaly*

> Jualan nasgor tengah malam di zona karantina. Periksa KTP, racik pesanan, usir Alomani yang menyamar!

Game yang dibuat **Tahu Kencrot Studio** untuk **Gamevidia by Arkavidia 11.0** (HMIF ITB), babak penyisihan 27 November – 6 Desember 2026, dengan tema **"Back to Basics"**.

▶️ **Main di browser / download Windows:** [itch.io — Dapur Alomani](https://ITCH_USERNAME.itch.io/dapur-alomani) <!-- ganti dengan link itch.io kalian -->

<!-- Tambahkan screenshot di sini, misalnya:
![Food truck](docs/screenshot_foodtruck.png)
![Battle](docs/screenshot_battle.png)
-->

---

## 📖 Cerita

Malam itu food truck Bang Jaka mogok di tengah **Zona Karantina Wabah Alomani**, makhluk yang menyamar sebagai manusia. Bengkel tutup, dan ongkos derek darurat keluar zona merah dipatok **Rp400.000**. Selama **3 malam**, Bang Jaka harus tetap berjualan untuk mengumpulkan ongkos pulang, sambil waspada pada "pembeli" yang gelagatnya tidak wajar.

## 🎯 Interpretasi Tema "Back to Basics"

Bertahan hidup dengan hal-hal paling dasar:
- memeriksa **kewajaran dasar manusia**: fisik, KTP, dan pesanan;
- memasak menu sederhana dari **3 bahan pokok**;
- melawan Alomani hanya dengan **peralatan dapur** dalam battle turn-based klasik dengan 3 aksi.

## 🕹️ Cara Bermain

1. **Periksa pembeli.** Klik **KTP** di rak dan buka **Rulebook** (buku di kiri bawah). Cocokkan fisik, KTP (foto, kelurahan, stempel izin karantina), dan pesanan dengan aturan malam itu.
2. **Pembeli wajar?** Klik **3 bahan** di konter sesuai resep di papan menu, lalu tekan **SAJIKAN**.
3. **Curiga Alomani?** Tekan **SOS!** untuk masuk mode battle.
4. **Battle:**
   - Pukul (Wajan): 8 damage.
   - Lempar (Sambal): 4 damage dan membuat serangan Alomani berikutnya -50%.
   - Sembuh (Nasi): +12 HP, stok 2 kali per malam.
5. Kumpulkan **Rp400.000** sampai akhir Malam 3 tanpa terlalu banyak salah.

| Kontrol | Aksi |
|---|---|
| Mouse (klik kiri) | Semua interaksi |
| `1` / `2` / `3` | Pukul / Lempar / Sembuh saat battle |
| `Esc` | Menutup Settings |

### Kesalahan & Ending

Ada dua jenis kesalahan. **Alomani Lolos** terjadi kalau Alomani dilayani atau dibiarkan pergi. **Salah Tuduh** terjadi kalau warga asli di-SOS. Batas aman totalnya 3 kesalahan.

| Ending | Syarat |
|---|---|
| 🚚 **1 — Lolos dari Zona Karantina** | Kesalahan ≤ 3 dan uang ≥ Rp400.000 |
| 👹 **2A — Bangkrut Diserbu Alomani** | Kesalahan > 3, didominasi Alomani Lolos |
| 🚓 **2B — Lapak Disegel Polisi** | Kesalahan > 3, didominasi Salah Tuduh |
| 🔒 **2C — Terjebak Lockdown Penuh** | Kesalahan ≤ 3, tapi uang < Rp400.000 |
| 💀 **Game Over** | HP habis saat battle → bisa *Coba Lagi Hari Ini* |

## ✨ Fitur

- 3 malam dengan aturan Rulebook yang bertambah tiap malam (kumulatif).
- 18 pembeli dengan petunjuk berlapis: fisik, KTP, dan pesanan.
- Bar kesabaran per pembeli.
- Racik 3 bahan dengan wajan yang berubah sesuai masakan.
- Battle turn-based dengan animasi wajan, sambal, dan nasi.
- 4 ending dan Game Over yang mengulang malam yang sama.
- Prolog bergambar, main menu, dan settings volume BGM/SFX (tersimpan otomatis).
- Tersedia untuk Web (browser) dan Windows (.exe).

---

## 👥 Tim — Tahu Kencrot Studio

| Nama | Peran |
|---|---|
| **Rakan Ghazian Adiwijaya** | Ketua Tim & Game Artist |
| **Muhammad Faris Dhiyayl Haq Sarbini** | Project Manager & Game Programmer |
| **Ahmad Abdan Syakuro** | Game Designer |
| **Muhammad Nael Fadly** | Audio Composer |

---

## 🛠️ Menjalankan dari Source

**Kebutuhan:** [Godot Engine 4.7](https://godotengine.org/) versi standar (bukan .NET). Proyek memakai renderer **Compatibility** agar bisa diekspor ke Web.

```bash
git clone https://github.com/morganyte/dapur-alomani.git
```

1. Buka Godot → **Import** → pilih `project.godot`.
2. Tunggu proses import aset selesai.
3. Tekan **F5**. Game dimulai dari Main Menu.

### Export

| Target | Catatan penting |
|---|---|
| **Web** | `Variant → Thread Support: OFF`, `VRAM Compression → For Desktop: ON`, filter include `*.csv`, exclude `tests/*`. Nama file wajib `index.html`. Zip **isi** foldernya, bukan foldernya. |
| **Windows** | `Embed PCK: ON` supaya hasilnya cukup 1 file `.exe`. |

Audio Web memakai mode **Stream** (`audio/general/default_playback_type.web = Stream`), dan bus `BGM`/`SFX` didefinisikan di `default_bus_layout.tres`. Jangan dihapus, karena tanpa itu game tidak bersuara di browser.

> Sebelum export: pastikan `const DEBUG := false` di `scripts/inspeksi.gd`.

## 📁 Struktur Proyek

```
dapur-alomani/
├── art/                 # Aset grafis (Rakan)
│   ├── battle/          #   food truck, Bang Jaka, Ambacong, wajan
│   ├── bg/              #   background food truck, main menu, lampu
│   ├── characters/      #   base, baju, kepala, aksesori, foto KTP (modular)
│   ├── endings/         #   ilustrasi 4 ending
│   ├── prolog/          #   2 panel prolog
│   ├── prop/            #   bahan masakan, KTP, rulebook
│   └── ui/              #   tombol gerobak, bubble, KTP, judul, wajan
├── audio/
│   ├── bgm/             # ambien jangkrik, BGM inspeksi, BGM battle
│   └── sfx/             # klik, bel, sizzle, koin, SOS, pukul, dll.
├── data/                # Data game (CSV): pembeli, rulebook, hari, menu, kelurahan
├── scenes/              # main_menu, settings, prolog, inspeksi (food truck), battle
├── scripts/
│   ├── autoload/        # game_state.gd (aturan & ekonomi), audio.gd (BGM/SFX & volume)
│   └── *.gd             # logika tiap scene
├── shaders/             # glitch.gdshader (efek wajah Alomani)
├── tests/               # tes otomatis & pengambil screenshot
└── ui/                  # tema UI + fonts/
```

## 📝 Mengubah Data Game (tanpa coding)

Semua konten ada di folder `data/` dalam format CSV, jadi bisa diedit lewat Excel atau Google Sheets lalu disimpan ulang sebagai CSV UTF-8:

| File | Isi |
|---|---|
| `pembeli.csv` | 18 pembeli: nama, wajah/baju/aksesori, data KTP, pesanan, dialog, petunjuk Alomani |
| `rulebook.csv` | Aturan dan malam mulai berlakunya |
| `hari.csv` | Tanggal kalender & durasi kesabaran per malam |
| `menu.csv` | Menu, harga, dan 3 bahan tiap resep |
| `kelurahan.csv` | Daftar kelurahan di dalam/luar zona karantina |

Angka ekonomi dan battle (target Rp400.000, damage, HP, denda) ada di konstanta paling atas `scripts/autoload/game_state.gd`.

> CSV di-import dengan mode **Keep File** (`*.csv.import` → `importer="keep"`). Jangan ubah ke mode *Translation*.

## 🧪 Tes Otomatis

Mensimulasikan seluruh permainan (3 malam) untuk 7 skenario: Ending 1, 2A, 2B, 2C, salah tuduh, serta game over → ulang hari.

```bash
godot --headless --path . res://tests/test_loop.tscn
# Output akhir: "RINGKASAN TES: SEMUA LULUS"
```

Ambil screenshot semua layar (butuh renderer, bukan headless). Hasilnya tersimpan di folder `user://` Godot:

```bash
godot --path . res://tests/screenshot.tscn
godot --path . res://tests/shot_battle.tscn
```

---

## 🎵 Kredit Aset Pihak Ketiga

Seluruh ilustrasi, karakter, UI, dan logo dibuat oleh **Rakan Ghazian Adiwijaya**. Audio diolah dan diedit oleh **Muhammad Nael Fadly** dari sumber berikut:

### Freesound.org

| Dipakai untuk | Sumber | Pembuat | Lisensi |
|---|---|---|---|
| Ambien jangkrik | [Quiet Night Atmosphere – Soft Crickets](https://freesound.org/s/857163/) | Goldenboy76 | CC0 |
| Bell ding | [Ding Ding Small Bell](https://freesound.org/s/173932/) | JohnsonBrandEditing | CC0 |
| Starter mobil rusak | [Car Being Stolen.wav](https://freesound.org/s/647713/) | z1mapster | CC0 |
| Heal (makan) | [Chewing, Carrot, A.wav](https://freesound.org/s/412068/) | InspectorJ | CC BY 4.0 |
| Kertas | [Page Turn - Please Turn Over (PTO)](https://freesound.org/s/63318/) | flag2 | CC BY 4.0 |
| Coin | [level-up-01](https://freesound.org/s/337049/) | shinephoenixstormcrow | CC BY 3.0 |
| SOS alarm | [Security Alarm](https://freesound.org/s/381957/) | JSilverSound | CC0 |
| Pan hit | [pan hit6.wav](https://freesound.org/s/202010/) | ryancacophony | CC0 |
| Button click | [Button Press Click](https://freesound.org/s/877258/) | adamdavidsmith | CC0 |
| Pan sizzle | [Frying](https://freesound.org/s/194806/) | Hannebu | CC0 |
| Pan sizzle | [Sizzling.aif](https://freesound.org/s/85468/) | JasonElrod | CC BY 3.0 |

### YouTube

| Dipakai untuk | Judul | Channel |
|---|---|---|
| BGM inspeksi | [CURIOUS DETECTIVE](https://www.youtube.com/watch?v=ydICouoDVd0) | Melodic Flow Studio |
| BGM battle | [Cinematic Drums Epic Percussion Background Music](https://www.youtube.com/watch?v=Ed-BZ29IRwE) | Alec Koff Label |
| Bel pelanggan | [Doorbell (Ding Dong)](https://www.youtube.com/watch?v=K7jPUJDmWa0) | Sound Library |
| Alomani menyerang | [Punch & Impact Sound Effects](https://www.youtube.com/watch?v=fSk5oYFsQ3Q) | Celestial SFX |
| Pan hit (tambahan) | [link](https://www.youtube.com/watch?v=08EqQPIvHOU) | — |

### Font & Tools

- **Fonts:** [Nunito](https://fonts.google.com/specimen/Nunito), [Saira Stencil One](https://fonts.google.com/specimen/Saira+Stencil+One), [Patrick Hand](https://fonts.google.com/specimen/Patrick+Hand), semuanya [SIL Open Font License 1.1](https://openfontlicense.org/). File lisensi ada di `ui/fonts/`.
- **Engine:** [Godot Engine](https://godotengine.org/) 4.7 (MIT License).

---

## 📄 Lisensi

© 2026 Tahu Kencrot Studio. Hak cipta kode dan aset buatan tim dimiliki oleh anggota tim. <!-- Ganti jika tim memilih lisensi open-source tertentu (misalnya MIT untuk kode). -->
Aset pihak ketiga mengikuti lisensinya masing-masing seperti tercantum di atas.

<p align="center"><i>Dibuat untuk Gamevidia by Arkavidia 11.0 · HMIF ITB</i></p>
