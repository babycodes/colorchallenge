# Super Game

Super Game berisi tiga permainan offline dalam satu APK. Pilih **Color Challenge**, **Segaris**, atau **Cardboard Rider** dari menu pembuka. Super Game mendukung Android 7.0 atau lebih baru dan memakai ID aplikasi `id.kromaklub`.

## Cardboard Rider

Mainkan kampanye Cardboard Rider dalam posisi layar mendatar. Sentuh di mana saja pada separuh kiri layar dan geser untuk bergerak, menunduk, atau memanjat. Joystick muncul di titik sentuhan dan hilang saat jari dilepas. Kumpulkan kelima bagian kostum dan gunakan ikon kardus di meja rakit untuk membuka jurus. Aksi yang tersedia ditampilkan di sisi kanan.

Rakit kostum untuk memakai **Api** dan ultimate **Kobaran Raja**. Setiap boss di level 10, 20, sampai 1.000 memberi satu paket skill dan ultimate yang langsung masuk koleksi. Ada 100 hadiah boss di 10 keluarga warna, dengan variasi seperti tembakan kipas, perisai, pemulihan, dan zona serangan. Hadiah boss yang sama hanya masuk sekali.

Buka **Jeda → Koleksi Skill** untuk melihat pasangan skill dan ultimate, memfilter menurut warna, dan mengurutkan menurut spesialisasi. Bawa satu sampai lima paket. Jika slot penuh, simpan satu paket ke koleksi sebelum membawa yang lain. Ketuk ikon jurus untuk memakai skill aktif dan ikon ultimate untuk pasangannya. Tahan lalu lepas ikon jurus untuk memilih paket lain yang dibawa. Ultimate Portal dan Naga tetap memakai stack.

Setelah menyelesaikan level 1.000, buka **Pilih Level** dari layar tamat atau menu jeda untuk memainkan ulang level 1–1.000 dengan koleksi dan susunan skill yang tersimpan. Save lama mendapat hadiah dari boss yang levelnya sudah terlewati. Save yang sudah tamat langsung mendapat seluruh koleksi.

Menu jeda menyediakan mode **Mulus · 60 FPS** dan **Hemat · 30 FPS**. Pilihan tersimpan di perangkat. Angka ini adalah target tampilan, sementara simulasi permainan berjalan pada 60 Hz di kedua mode.

Level 1–100 menggunakan kampanye asli, termasuk Tambang Karton di level 61–70. Level 101–1.000 menambah rute dengan generator dan area kampanye. Pembaruan dari Super Game 2.3.1 membawa nomor level Cardboard Rider ke peta baru dan memulai pemain di awal level tersebut.

Dasar versi ini adalah [Cardboard Rider campaign 3c34e3f](https://github.com/babycodes/cardboard-rider/tree/3c34e3fdbde153aad76c913fd49c4fe41096b091).

## Segaris

Mulai di ▶, lewati setiap titik tepat sekali, lalu akhiri di ★. Gunakan sentuhan atau geser untuk menggambar. Progres, jalur, dan level terbuka disimpan di Super Game. Progres dari pemasangan Segaris mandiri tersimpan terpisah.

Segaris menggambar papan dengan Android Canvas dan menyimpan progres di SharedPreferences. Jika pernah bermain di Super Game 2.0 pada instalasi yang sama, pilih **Pulihkan progres versi lama** di layar pilihan level. Pembaca WebView lokal hanya digunakan saat pemain meminta impor simpanan lama.

Generator papan native mempertahankan seed dari [Segaris dd58146](https://github.com/babycodes/segaris/tree/dd58146ac6d7cc2159856befc03c16c9caa03dac), yang berasal dari [Papayu GameHub](https://github.com/babycodes/papayu_gamehub/tree/105c381).

## Color Challenge

1. Geser kartu atau gunakan tombol panah untuk memilih palet **Spektrum**, **Pesisir**, **Pasar Sore**, atau **Awan Gula**. Setiap palet memuat 16 warna target. Ketuk tombol pemain di kanan atas untuk mengubah nama atau jumlah pemain.
2. Atur durasi 10–120 detik dan ketuk **Mulai misi** untuk melihat target bersama. Setelah siap, ketuk **Mulai mencari** untuk memulai hitung mundur. Tombol **Buka kamera** muncul setelah 10 detik berlalu dan tetap tersedia ketika hitungan mencapai nol.
3. Arahkan kotak bidik ke bagian benda yang mewakili warnanya. Latar mengikuti warna rata-rata di kotak bidik. Ketuk **Ambil foto** sekali per pemain. Foto langsung disimpan, lalu pemain melanjutkan dari layar hasil foto.
4. Skor dan peringkat dihitung setelah semua pemain mengambil foto. Bandingkan skor dan foto semua pemain. **Bagikan hasil** membuat gambar ringkasan lewat menu berbagi Android.

Skor dihitung dari jarak warna CIELAB antara target dan area tengah frame. Semakin kecil jaraknya, semakin tinggi skornya. Foto disimpan sementara di cache aplikasi.

## Unduh APK release

Buka [GitHub Releases](https://github.com/babycodes/colorchallenge/releases/latest) dan unduh APK langsung dari bagian **Assets**.

- Pilih `super-game-arm64-v8a.apk` untuk HP ARM 64-bit.
- Pilih `super-game-armeabi-v7a.apk` untuk HP ARM 32-bit.

Saat berpindah dari APK debug lama, Android memperlakukan APK release yang ditandatangani dengan kunci berbeda sebagai instalasi baru. Menghapus APK debug juga menghapus progres lokalnya.

## Build dan tanda tangani APK release

Butuh JDK 17 atau 21, Android SDK Platform 35, Build Tools 35.0.0, dan editor Godot 4.7.2. Setel `ANDROID_HOME` ke direktori SDK. Gunakan `godot` di PATH atau setel `GODOT_BIN`. Gradle mengemas proyek Godot ke dalam APK.

```sh
./gradlew testDebugUnitTest lintRelease
bash tools/test-cardboard-rider.sh
ANDROID_HOME=/path/to/sdk \
RELEASE_KEYSTORE=/secure/super-game.p12 \
RELEASE_KEY_ALIAS=super-game \
RELEASE_STORE_PASS_FILE=/secure/password \
bash tools/build-release-apks.sh /path/to/release-output
```

Build memakai keystore PKCS#12 dengan satu kata sandi untuk keystore dan kunci. Simpan keystore dan berkas kata sandi di luar repo. Gunakan kunci release yang sama untuk pembaruan berikutnya. GitHub Actions memeriksa build release dan tes tanpa kredensial penandatanganan.
