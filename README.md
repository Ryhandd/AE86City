<div align="center">

<img src="docs/logo.png" width="112" alt="Logo AE86 City">

# AE86 City

**Game menyetir Toyota AE86 di kota low-poly, untuk Windows, Android, dan iOS**

Keliling kota besar, drift, balapan melawan rekor sendiri, atau antar tahu malam-malam. Mesinnya dihitung dari data asli 4A-GE, giginya bisa manual atau otomatis.

[![Release](https://img.shields.io/github/v/release/Ryhandd/AE86City?style=for-the-badge&color=ff9f1c&labelColor=0b0f14)](https://github.com/Ryhandd/AE86City/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/Ryhandd/AE86City/total?style=for-the-badge&color=c6ff4a&labelColor=0b0f14)](https://github.com/Ryhandd/AE86City/releases)
[![Build](https://img.shields.io/github/actions/workflow/status/Ryhandd/AE86City/build.yml?style=for-the-badge&labelColor=0b0f14&label=build)](https://github.com/Ryhandd/AE86City/actions/workflows/build.yml)
![Godot](https://img.shields.io/badge/Godot-3.5-478cbf?style=for-the-badge&logo=godotengine&logoColor=white&labelColor=0b0f14)
![License](https://img.shields.io/badge/license-MIT-a9b5c1?style=for-the-badge&labelColor=0b0f14)

[**Download versi terbaru**](https://github.com/Ryhandd/AE86City/releases/latest) · [Changelog](CHANGELOG.md) · [Laporkan masalah](https://github.com/Ryhandd/AE86City/issues)

<br>

<img src="docs/preview.jpg" width="100%" alt="Toyota AE86 di persimpangan kota low-poly">

<sub>Kota dan mobil yang sama dengan yang ada di dalam game.</sub>

</div>

---

## Daftar isi

- [Fitur](#fitur)
- [Tampilan](#tampilan)
- [Unduh dan pasang](#unduh-dan-pasang)
- [Kontrol](#kontrol)
- [Pengaturan](#pengaturan)
- [Cara kerja mesin](#cara-kerja-mesin)
- [FAQ](#faq)
- [Struktur proyek](#struktur-proyek)
- [Build sendiri dan membuat rilis](#build-sendiri-dan-membuat-rilis)
- [Lisensi](#lisensi)

## Fitur

| | Fitur | Keterangan |
|---|---|---|
| 🏎️ | **Mesin 4A-GE** | 1587 cc, 4 silinder segaris, 130 PS, 149 Nm. Tenaga dihitung dari kurva torsi, bukan angka kecepatan tetap. |
| ⚙️ | **Manual atau otomatis** | Girboks T50 5 percepatan plus mundur. Bisa pindah gigi sendiri atau diserahkan ke mobil. |
| 🦶 | **Kopling pilihan** | Khusus manual: kopling otomatis (bawaan) atau diinjak sendiri. |
| 🧱 | **Tabrakan yang wajar** | Nabrak atau nempel di mobil lain tidak mematikan mesin. Ban belakang yang selip, lalu mobil bisa langsung mundur. |
| 🌀 | **Drift rem tangan** | Belok sambil menarik rem tangan, lalu tahan gas. Ban yang selip berasap, berdecit, dan meninggalkan bekas di aspal. |
| 🏆 | **Skor drift** | Makin miring, kencang, dan lama, makin besar. Sambung drift-nya untuk pengali sampai x5. Nabrak, hangus. |
| 🗺️ | **Kota besar** | Empat kota disambung jadi satu: 9 perempatan berlampu merah, jalan tepi, dan peta kecil yang bisa dibesarkan. |
| ⏱️ | **Balapan waktu** | Tiga rute dengan gerbang. Rekormu tersimpan dan muncul lagi sebagai mobil bayangan. |
| 📦 | **Antar tahu** | Ambil di toko, antar sebelum waktunya habis. Rem mendadak, belok kasar, dan tabrakan merusak tahunya. |
| 🌙 | **Siang, sore, malam** | Waktunya berjalan sendiri atau dikunci. Malam hari lampu jalan, jendela, dan lampu mobil menyala. |
| 📸 | **Mode foto dan replay** | Kamera bebas untuk memotret, dan putar ulang 20 detik terakhir dari empat sudut, bisa gerak lambat. |
| 🚦 | **Lalu lintas hidup** | 20 mobil NPC (14 di HP) yang belok, pindah lajur, patuh lampu merah, parkir, dan menyalakan sein. |
| 🏃 | **Karakter utama** | Pembalap dengan animasi diam, jalan, lari, dan lompat. Di mobil dia duduk dan memutar setir. |
| 🎛️ | **Meteran analog** | Jarum putaran mesin, kecepatan km/jam, posisi gigi, serta pedal gas dan kopling. |
| 📱 | **Tombol sentuh** | Setir, gas, rem, rem tangan, dan gigi bisa ditekan bersamaan dengan beberapa jari. |
| 🎮 | **Gamepad** | Stik tata letak Xbox bisa dipakai untuk semuanya, termasuk menu. |
| 🎥 | **Kamera bebas** | Dari kursi sopir, atau dari luar dan bisa diputar 360 derajat. Saat jalan kaki juga bisa dari belakang karakter. |
| 🔊 | **Suara mesin** | Nadanya mengikuti putaran mesin, lengkap dengan suara starter. |
| 🪶 | **Ringan** | Unduhan sekitar 12 sampai 28 MB. APK-nya tidak meminta izin apa pun, termasuk internet. |

## Tampilan

<div align="center">

| Kursi sopir | Kamera luar |
|:---:|:---:|
| <img src="docs/screenshots/kabin.jpg" width="420" alt="Menyetir dari kursi sopir"> | <img src="docs/screenshots/kamera-luar.jpg" width="420" alt="Kamera dari belakang mobil"> |
| **Drift** | **Malam hari** |
| <img src="docs/screenshots/drift.jpg" width="420" alt="Drift dengan asap ban dan skor"> | <img src="docs/screenshots/malam.jpg" width="420" alt="Kota di malam hari dengan lampu mobil"> |
| **Balapan waktu** | **Peta kota** |
| <img src="docs/screenshots/balapan.jpg" width="420" alt="Balapan waktu melawan mobil bayangan"> | <img src="docs/screenshots/peta.jpg" width="420" alt="Peta besar dengan letak balapan dan toko tahu"> |
| **Tombol sentuh di HP** | **Pengaturan** |
| <img src="docs/screenshots/android.jpg" width="420" alt="Tombol sentuh di HP"> | <img src="docs/screenshots/pengaturan.jpg" width="420" alt="Halaman Pengaturan"> |

</div>

## Unduh dan pasang

Semua berkas ada di halaman [Releases](https://github.com/Ryhandd/AE86City/releases/latest).

| Perangkat | Berkas | Cara pasang | Status uji |
|---|---|---|---|
| **Windows** 64-bit | `AE86-City-Windows.zip` | Ekstrak, lalu buka `AE86 City.exe`. | ✅ Diuji |
| **Android** 4.4 ke atas | `AE86-City.apk` | Buka berkasnya, izinkan "Instal aplikasi tidak dikenal" kalau diminta. | ⚠️ Baru di emulator |
| **iPhone dan iPad**, iOS 12 ke atas | `AE86-City-iOS.ipa` | Pasang lewat [Sideloadly](https://sideloadly.io) atau [AltStore](https://altstore.io) dengan Apple ID sendiri. | ⚠️ Baru menu, di simulator |

> [!NOTE]
> Berkas iOS belum ditandatangani, jadi tidak bisa dibuka langsung di iPhone. Dengan Apple ID gratis, aplikasinya perlu dipasang ulang setiap 7 hari.

## Kontrol

### Laptop dan PC

| Tombol | Jalan kaki | Di dalam mobil |
|---|---|---|
| <kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> | Jalan | Gas, setir kiri, rem, setir kanan |
| <kbd>E</kbd> | Masuk mobil | Turun |
| <kbd>Spasi</kbd> | Lompat | Rem tangan |
| <kbd>Shift</kbd> | Lari | Kopling (mode injak sendiri, bisa juga <kbd>Q</kbd>) |
| <kbd>]</kbd> dan <kbd>[</kbd> | | Naik dan turun gigi, urutannya R, N, 1, 2, 3, 4, 5 |
| <kbd>1</kbd> sampai <kbd>5</kbd>, <kbd>N</kbd>, <kbd>R</kbd> | | Langsung pilih gigi |
| <kbd>F</kbd> | | Starter, kalau mesin mati |
| <kbd>C</kbd> | Ganti kamera | Ganti kamera, lalu geser mouse untuk memutarnya |
| <kbd>T</kbd> | | Balikkan mobil |
| <kbd>Enter</kbd> | | Mulai balapan atau antar tahu, saat berada di lingkarannya |
| <kbd>V</kbd> | | Replay |
| <kbd>P</kbd> | Mode foto | Mode foto |
| <kbd>M</kbd> | Peta besar | Peta besar |
| <kbd>Esc</kbd> | Jeda | Jeda |

### Gamepad

| Tombol | Jalan kaki | Di dalam mobil |
|---|---|---|
| Stik kiri | Jalan | Setir |
| Stik kanan | Menengok | Memutar kamera |
| RT dan LT | | Gas dan rem |
| A | Lompat | Rem tangan |
| B | | Kopling (mode injak sendiri) |
| RB dan LB | Lari (RB) | Naik dan turun gigi |
| X | Masuk mobil | Turun |
| Y | Ganti kamera | Ganti kamera |
| Panah atas, bawah, kanan | | Balikkan mobil, starter, mulai balapan |
| Back dan Start | Peta besar, jeda | Peta besar, jeda |

### HP dan tablet

- **Jalan kaki:** jempol kiri untuk jalan, geser sisi kanan untuk menengok. Tombol **MASUK** muncul saat dekat mobil.
- **Menyetir:** panah kiri dan kanan untuk setir, **GAS** dan **REM** di kanan, panah atas dan bawah untuk gigi.
- **Kamera:** ketuk **KAM**, lalu geser layar untuk memutarnya.
- **Kopling injak sendiri:** tahan **KOPLING**, ketuk panah atas, tahan **GAS**, lalu lepas **KOPLING**. Tombol **START** muncul kalau mesin mati.
- **Peta:** ketuk peta kecil untuk membesarkannya.
- **Balapan dan antar tahu:** masuk ke lingkarannya di jalan lalu ketuk **MULAI**, atau pilih dari menu jeda.
- **Mode foto dan replay:** dari menu jeda. Tombol **REPLAY** juga muncul sesudah drift yang bagus.

## Pengaturan

| Opsi | Pilihan | Bawaan |
|---|---|---|
| Transmisi | Manual, Otomatis | Manual |
| Kopling (khusus manual) | Injak sendiri, Otomatis | Otomatis |
| Suara | 0 sampai 100 | 80 |
| Kecepatan kamera | 20 sampai 200 | 100 |
| Waktu | Berjalan (satu hari 18 menit), Siang, Sore, Malam | Berjalan |
| Jarak pandang | Dekat, Sedang, Jauh (makin jauh makin berat) | Sedang |
| Layar penuh (laptop) | Mati, Nyala | Mati |
| Tombol sentuh di layar | Mati, Nyala | Nyala di HP, mati di laptop |

## Cara kerja mesin

```mermaid
flowchart LR
    A[Pedal gas] --> B[Kurva torsi 4A-GE]
    B --> C[Kopling<br/>maks. 240 Nm]
    C --> D[Girboks T50<br/>dan gardan 4,3]
    D --> E[Ban belakang<br/>maks. 5500 N]
    E --> F[Mobil]
    F -- laju roda --> C
```

| Bagian | Angka yang dipakai |
|---|---|
| Tenaga puncak | 130 PS di 6600 rpm |
| Torsi puncak | 149 Nm di 5200 rpm |
| Putaran langsam dan batas | 850 rpm dan 7700 rpm |
| Rasio gigi 1 sampai 5 | 3,587 / 2,022 / 1,384 / 1,000 / 0,861 |
| Rasio mundur dan gardan | 3,48 dan 4,3 |
| Massa mobil dan sopir | 1000 kg |
| Penggerak | Roda belakang |
| 0 sampai 100 km/jam | Sekitar 8 detik, diukur di dalam game |

Kalau gaya di roda melebihi daya cengkeram ban, bannya selip lebih dulu. Karena itu mesin tidak ikut berhenti saat mobil tertahan tembok. Di mode **Injak sendiri**, mesin tetap bisa mati kalau kopling dilepas terlalu cepat di gigi tinggi, atau kalau mobil direm sampai berhenti tanpa menginjak kopling.

## FAQ

<details>
<summary><b>Mobilnya tidak jalan waktu digas.</b></summary>

Giginya masih di N. Tekan <kbd>]</kbd>, atau panah atas di HP, sampai angka 1 muncul di samping meteran.
</details>

<details>
<summary><b>Mesinnya mati terus.</b></summary>

Itu terjadi di mode kopling **Injak sendiri**. Tekan <kbd>F</kbd> atau **START** untuk menyalakan lagi, atau ubah **Pengaturan → Kopling** ke **Otomatis**.
</details>

<details>
<summary><b>Tidak bisa turun gigi atau masuk gigi mundur.</b></summary>

Mundur cuma bisa saat mobil hampir berhenti. Turun gigi ditolak kalau putaran mesinnya akan melewati batas, jadi rem dulu.
</details>

<details>
<summary><b>Gamenya patah-patah.</b></summary>

Ubah **Pengaturan → Jarak pandang** ke **Dekat**.
</details>

<details>
<summary><b>Tidak ada suara di HP.</b></summary>

Naikkan volume media, lalu cek **Pengaturan → Suara** di dalam game. Kalau masih sunyi, buat [issue](https://github.com/Ryhandd/AE86City/issues) berisi tipe HP dan versi Android-nya.
</details>

<details>
<summary><b>Bagaimana cara drift?</b></summary>

Ngebut sampai sekitar 40 km/jam, belokkan setir, ketuk rem tangan (<kbd>Spasi</kbd>), lalu tahan gas sambil tetap mengarahkan setir. Lepas setir untuk meluruskan mobil.
</details>

<details>
<summary><b>Foto dari mode foto tersimpan di mana?</b></summary>

Di folder **Pictures → AE86 City**, atau **Download → AE86 City** di HP. Kalau HP-nya tidak mengizinkan, tombol di layar disembunyikan sebentar supaya bisa diambil dengan tangkapan layar biasa.
</details>

## Struktur proyek

```
AE86City/
├── project.godot            # setelan proyek dan tombol
├── scene.tscn               # scene utama
├── mesin 4a-ge.gd           # mesin, kopling, dan girboks (satuan asli)
├── toyota ae86.gd / .tscn   # mobil: roda, tabrakan, suara, kamera luar
├── player.gd / .tscn        # jalan kaki, fpp.gd untuk arah pandang
├── pembalap 1.*             # model dan animasi karakter utama
├── lalu lintas.gd           # memunculkan mobil NPC, lampu merah, giliran di persimpangan
├── jalur.gd                 # peta lajur 5 x 5 jalan, sambungan, dan tempat parkir
├── kota.gd                  # menyambung 4 kota: marka jalan, lampu merah, rona gedung
├── mobil npc.gd / .tscn     # cara tiap mobil NPC menyetir
├── car npc 1-5.glb          # model mobil NPC, disatukan oleh impor mobil npc.gd
├── bekas ban.gd             # jejak ban di aspal
├── skor drift.gd            # poin, pengali, dan rekor drift
├── acara.gd                 # balapan waktu, mobil bayangan, dan antar tahu
├── studio.gd                # mode foto dan replay
├── sopir.gd                 # karakter yang duduk dan memegang setir
├── town 1.glb / .tscn       # satu kota, dioptimalkan oleh impor kota.gd
├── hud.gd, meteran.gd       # petunjuk dan meteran analog
├── peta.gd                  # peta kecil dan peta besar
├── gamepad.gd               # tombol stik saat jalan kaki dan menyetir
├── sentuh.gd                # tombol sentuh untuk HP
├── menu.gd / .tscn          # menu, jeda, pengaturan, dan daftar kontrol
├── pengaturan.gd, rekor.gd  # menyimpan pilihan dan rekor pemain
├── cahaya.gd / .shader      # jam, lampu malam, dan pencahayaan ringan untuk laptop kentang
├── langit.shader            # langit siang, sore, dan malam berbintang
├── suara/  ikon/  font/
├── docs/                    # gambar README
├── export_presets.cfg       # Windows, Android, iOS, dan Android untuk emulator
└── .github/                 # build iOS serta uji di emulator dan simulator
```

## Build sendiri dan membuat rilis

Buka `project.godot` dengan [**Godot 3.5**](https://godotengine.org/download/archive/3.5-stable/) (bukan Godot 4), pasang export template 3.5, lalu ekspor:

```sh
godot --no-window --export "Windows" "AE86 City.exe"
godot --no-window --export "Android" "AE86-City.apk"
```

Preset Windows dan Android memakai export template dari folder di luar repo ini. Kosongkan **Custom Template → Release** di jendela Export kalau mau memakai template bawaan. APK dari preset ini belum ditandatangani, jadi tandatangani dulu dengan `apksigner` sebelum dipasang.

[GitHub Actions](.github/workflows/build.yml) berjalan otomatis:

| Pemicu | Yang dikerjakan |
|---|---|
| Push ke `main` | Build iOS, memainkan game di emulator Android, dan membukanya di simulator iPhone. Tangkapan layarnya tersimpan sebagai artifact. |
| Push tag | Build iOS dan mengunggah `.ipa` ke halaman Releases. |

Langkah rilis:

1. Naikkan `version/code` dan `version/name` (Android) serta `application/version` dan `application/short_version` (iOS) di `export_presets.cfg`, lalu tambah catatan di [`CHANGELOG.md`](CHANGELOG.md).
2. `git tag X.Y.Z && git push origin X.Y.Z`
3. Unggah APK dan ZIP Windows ke rilis yang sama.

## Lisensi

[MIT](LICENSE) © 2026 Ryhandd. Kecuali font Xolonium, yang memakai [SIL Open Font License](font/Xolonium%20LICENSE.txt).

Game ini proyek penggemar dan tidak berafiliasi dengan Toyota.

---

<div align="center">

Dibuat oleh **[Ryhandd](https://github.com/Ryhandd)** · Kalau suka game-nya, kasih ⭐ di repo ini.

</div>
