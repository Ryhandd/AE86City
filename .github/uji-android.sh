#!/bin/bash
# Main sebentar di emulator Android: masuk mobil, gigi 1, gas. Lalu cek suara yang benar-benar keluar.
set -u
APP=com.ryhandd.ae86city
mkdir -p foto
adb shell settings put secure immersive_mode_confirmations confirmed
adb install -r emulator.apk || exit 1
adb logcat -c
adb shell monkey -p $APP -c android.intent.category.LAUNCHER 1 > /dev/null
sleep 25

foto() { adb exec-out screencap -p > "foto/$1.png"; }
# Koordinat memakai satuan tampilan game (1280 x 720)
ketuk() { adb shell input tap $(($1 * 3 / 2)) $(($2 * 3 / 2)); }
geser() { adb shell input swipe $(($1 * 3 / 2)) $(($2 * 3 / 2)) $(($3 * 3 / 2)) $(($4 * 3 / 2)) "$5"; }
suara() {
  adb shell dumpsys media.audio_flinger > "foto/suara-$1.txt"
  echo "== suara $1"
  grep -A6 "Signal power history" "foto/suara-$1.txt" | head -24
}

foto 1-menu
ketuk 200 268          # Main
sleep 3
foto 2-jalan
geser 150 570 260 570 350   # mendekat ke mobil
sleep 2
foto 3-dekat
ketuk 1160 450         # MASUK
sleep 4
foto 4-langsam
suara langsam
ketuk 1204 450         # naik ke gigi 1
sleep 1
geser 1180 610 1182 611 9000 &   # tahan GAS
sleep 5
foto 5-ngegas
suara ngegas
wait
sleep 4
foto 6-sesudah
ketuk 1228 52          # jeda
sleep 2
foto 7-jeda
ketuk 176 334          # Mode foto
sleep 2
ketuk 214 668          # Jepret
sleep 1
foto 8-mode-foto
adb shell find /sdcard/Pictures /sdcard/Download /sdcard/Documents -type f | tee foto/hasil-jepret.txt
sleep 5
ketuk 1104 668         # Tutup, kembali ke jeda
sleep 2
ketuk 295 268          # Balapan dan misi
sleep 2
foto 9-acara
ketuk 295 219          # Putaran Pusat
sleep 2
foto 10-hitung-mundur
sleep 4
foto 11-balapan
adb logcat -d | grep -iE "godot|SCRIPT|AudioTrack|libOpenSLES|FATAL" > foto/log.txt
echo "== log"; grep -iE "error|fatal|warn" foto/log.txt | head -20
adb shell pidof $APP || { echo "Game mati"; exit 1; }
grep -q "AE86 City.*png" foto/hasil-jepret.txt || { echo "Mode foto tidak menyimpan gambar"; exit 1; }
