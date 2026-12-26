# AE86 City

Game menyetir kecil: keliling kota low-poly pakai Toyota AE86. Jalan kaki, masuk mobil, lalu nyetir dengan gigi manual atau otomatis.

![AE86 City](gambar/ae86-city.jpg)

## Unduh

Ambil versi terbaru di [Releases](https://github.com/Ryhandd/AE86City/releases/latest).

| Perangkat | Berkas | Cara pasang |
|---|---|---|
| Windows 64-bit | `AE86-City-Windows.zip` | Ekstrak, buka `AE86 City.exe` |
| Android 4.4 ke atas | `AE86-City.apk` | Buka berkasnya, izinkan pemasangan dari sumber ini |
| iPhone dan iPad | `AE86-City-iOS.ipa` | Belum ditandatangani. Pasang lewat Sideloadly atau AltStore dengan Apple ID sendiri |

## Kontrol di laptop

| Tombol | Fungsi |
|---|---|
| W A S D | Jalan, atau gas, rem, dan setir |
| E | Masuk dan turun mobil |
| `]` dan `[` | Naik dan turun gigi: R, N, 1, 2, 3, 4, 5 |
| 1 sampai 5, N, R | Langsung pilih gigi |
| Spasi | Rem tangan |
| Shift atau Q | Kopling, kalau dipilih injak sendiri |
| F | Starter, kalau mesin mati |
| C, T, Esc | Ganti kamera, balikkan mobil, jeda |

Di HP semua tombolnya ada di layar.

Di **Pengaturan** bisa dipilih transmisi manual atau otomatis. Khusus manual, koplingnya bisa otomatis atau diinjak sendiri.

## Mesin

Memakai data 4A-GE: 4 silinder segaris, 1587 cc, 130 PS, 149 Nm, dengan girboks T50 5 percepatan. Saat ban belakang tidak sanggup menahan tenaganya, ban akan selip.

## Build sendiri

Buka proyek dengan **Godot 3.5** (bukan Godot 4). GitHub Actions membuat versi iOS dan mencoba game di emulator Android dan simulator iPhone setiap ada push ke `main`.

Font Xolonium memakai lisensi OFL, ada di folder `font`.
