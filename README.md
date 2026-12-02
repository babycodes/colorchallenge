# Super Game

Super Game berisi dua permainan offline dalam satu APK. Di layar pembuka, pilih **Color Challenge** untuk berburu warna lewat kamera atau **Segaris** untuk bermain puzzle satu garis. Keluar dari permainan untuk kembali ke menu.

Kedua permainan memakai antarmuka native Android dan mendukung Android 6.0 atau lebih baru. Pemasangan sebagai pembaruan menggunakan ID aplikasi Color Challenge yang sama, `id.kromaklub`.

## Segaris

Mulai di ▶, lewati setiap titik tepat sekali, lalu akhiri di ★. Gunakan sentuhan atau geser untuk menggambar. Progres, jalur, dan level terbuka disimpan di Super Game. Progres dari pemasangan Segaris mandiri tersimpan terpisah.

Segaris menggambar papan dengan Android Canvas dan menyimpan progres di SharedPreferences. Jika pernah bermain di Super Game 2.0 pada instalasi yang sama, pilih **Pulihkan progres versi lama** di layar pilihan level. Pembaca WebView lokal hanya digunakan saat pemain meminta impor simpanan lama.

Generator papan native mempertahankan seed dari [Segaris dd58146](https://github.com/babycodes/segaris/tree/dd58146ac6d7cc2159856befc03c16c9caa03dac), yang berasal dari [Papayu GameHub](https://github.com/babycodes/papayu_gamehub/tree/105c381).

## Color Challenge

1. Geser kartu atau gunakan tombol panah untuk memilih palet **Spektrum**, **Pesisir**, **Pasar Sore**, atau **Awan Gula**. Setiap palet memuat 16 warna target. Ketuk tombol pemain di kanan atas untuk mengubah nama atau jumlah pemain.
2. Atur durasi 20–120 detik dan ketuk **Mulai misi** untuk melihat target bersama. Setelah siap, ketuk **Mulai mencari** untuk memulai hitung mundur. Tombol **Buka kamera** muncul setelah 20 detik berlalu dan tetap tersedia ketika hitungan mencapai nol.
3. Arahkan kotak bidik ke bagian benda yang mewakili warnanya. Latar mengikuti warna rata-rata di kotak bidik. Ketuk **Ambil foto**, periksa temuanmu, lalu kunci foto untuk lanjut ke pemain berikutnya.
4. Skor dan peringkat dihitung saat foto terakhir dikunci. Bandingkan skor dan foto semua pemain. **Bagikan hasil** membuat gambar ringkasan lewat menu berbagi Android.

Skor dihitung dari jarak warna CIELAB antara target dan area tengah frame. Semakin kecil jaraknya, semakin tinggi skornya. Foto disimpan sementara di cache aplikasi.

## Build APK

Butuh JDK 17 atau 21 dan Android SDK dengan paket `platforms;android-35` serta `build-tools;35.0.0`. Setel `ANDROID_HOME` ke direktori SDK atau buka repo di Android Studio agar lokasi SDK terdeteksi.

```sh
./gradlew testDebugUnitTest lintDebug assembleDebug
```

APK debug tersedia di `app/build/outputs/apk/debug/app-debug.apk`. Untuk memasangnya di HP dengan USB debugging aktif:

```sh
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

Workflow **Android APK** di GitHub Actions menjalankan unit test dan lint, membangun APK, dan mengunggahnya sebagai artifact **super-game-debug**. Workflow berjalan saat push, pull request, atau dijalankan manual dari tab **Actions**.
