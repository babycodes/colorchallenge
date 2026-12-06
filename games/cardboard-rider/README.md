# Cardboard Rider

Platformer 2D di Godot 4.7. Temukan dua pelindung tangan, dua pelindung kaki, dan satu helm. Setiap potongan langsung muncul pada kostum. Bawa kelimanya ke meja rakit untuk mengaktifkan jurus.

## Menjalankan

Dari folder `game/`, jalankan `godot --path .`. Game juga bisa dibuka dari `project.godot` di Godot Editor.

| Input | Aksi |
|---|---|
| A/D atau ←/→ | Lari dan berbalik |
| Space, Z, atau ↑ | Lompat. Tahan untuk melompat lebih tinggi |
| W/S atau ↑/↓ di area tangga | Panjat atau turun. Space untuk lepas dari tangga |
| ↓ atau S di tanah | Menunduk dan berjalan pelan dengan hitbox lebih rendah |
| E | Aktifkan kostum di meja rakit |
| J | Gunakan jurus (lambang elemen di HUD) |
| K | Ultimate: **Portal** mengirim musuh ke alam lain (5 stack); **Naga** berubah menjadi Naga Besar 5 detik (2 stack) |
| M1 | Klik kiri: cakar saat Naga Besar, atau tombak cahaya saat elemen **Cahaya** |
| V | Dua naga menjepit musuh (khusus elemen **Naga**, cooldown 60 detik) |
| C | **Portal**: menghilang 4 detik; **Cahaya**: hujan void |
| F | Void: menyedot semua musuh di sekitar saat elemen **Portal** aktif (butuh 20 stack) |
| G | Rubah Api Biru saat elemen **Portal** aktif: 4 api biru di belakang pemain menembaki musuh otomatis |
| U | Ganti elemen |
| R lalu R lagi | Respawn ke checkpoint (konfirmasi 2,5 detik) |
| F2 lalu F2 lagi | Mulai ulang dan kosongkan progres (konfirmasi 2,5 detik) |
| F11 | Fullscreen |

## Rute dan jurus

1. Ambil potongan dekat titik awal, di atas peti pertama, dan setelah lubang pertama.
2. Panjat tangga dan lompat ke kanan untuk mengambil helm di platform atas.
3. Ambil pelindung kaki yang tersisa di atas peti setelah checkpoint, lalu gunakan meja rakit kedua.
4. Coba jurus pada Box Bot terakhir sebelum pintu keluar.

| Elemen | Efek |
|---|---|
| Api | Proyektil lurus yang mengurangi 1 HP |
| Es | Proyektil yang mengurangi HP sekaligus menumpuk frost. Musuh biasa membeku pada hit ke-1, ke-2, atau ke-3 sesuai undian saat muncul. Mini-boss butuh empat hit Es dan boss utama butuh lima. |
| Angin | Dorongan ke atas satu kali sampai mendarat dan tembakan yang berputar antara Hembusan, Pusaran, dan Bilah. |
| Cahaya | **J**: solar beam lurus sejauh 720 px. **C**: hujan void di area depan. **M1**: tombak bercahaya (3 damage). Rider memegang tombak selama elemen ini aktif. |
| Naga | Semburan naga: kerucut api ke depan, 3 kali damage dalam satu cast, menembus beberapa musuh. Ultimate **K** (2 stack) berubah menjadi Naga Besar selama 5 detik; klik kiri untuk cakar. Tekan **V** untuk memanggil dua naga yang menjepit musuh terdekat (masing-masing 5 damage, cooldown 60 detik). |
| Portal | Membuka empat portal di atas musuh terdekat (auto-aim, tanpa perlu menghadap), lalu hujan pedang yang terus membidik target bergerak. Ultimate **K** membawa musuh di sekitar ke alam lain. |


Hembusan mendorong target. Pusaran memperlambat target. Bilah lebih cepat dan dapat menembus satu target untuk mengenai target kedua. Angin tetap bisa ditembakkan saat dorongan ke atas sudah terpakai, sesuai cooldown.

Skill **G** (hanya saat elemen Portal dipilih dengan U) memanggil **Rubah Api Biru** selama 9 detik: empat api biru mengambang di belakang pemain dan menembakkan bola api biru ke musuh terdekat secara otomatis. Cooldown 15 detik dan ikut hilang bila kostum pecah.

Skill **C** (hanya saat elemen Portal dipilih dengan U) membuat Rider menghilang selama 4 detik: sprite memudar dan semua serangan diabaikan, dengan cooldown 10 detik.

Setiap musuh yang dikalahkan memberi **1 stack Portal** (boss 2). Tekan **K** dengan 5 stack untuk ultimate: musuh biasa di sekitar langsung dibawa ke alam lain, sedangkan boss menerima 6 damage dan terhenti sejenak. Stack **Portal** dan **Naga** dipisah: membunuh musuh saat elemen Portal aktif menambah stack Portal, saat elemen Naga aktif menambah stack Naga (elemen lain tidak menambah). Maksimal 99 per pool, ditampilkan di HUD sebagai `P x/20 · N x/2`. Stack tidak hilang saat kostum pecah. Dengan **20 stack**, tekan **F** untuk melepas **Void**: lubang hitam besar menyedot semua musuh biasa dalam radius 1100 px, sedangkan boss menerima 20 damage dan terhenti 1,5 detik.

Musuh bertanda **Lemah** menerima 2 damage dari elemen yang ditunjukkan. **Tahan** menunjukkan elemen yang ditolak. **Wajib** berarti hanya elemen yang ditunjukkan bisa mengurangi HP. Musuh tanpa tanda memakai damage biasa. Tembakan Es yang menghabiskan HP langsung mengalahkan musuh meski hit itu juga mencapai ambang beku.

Checkpoint aktif saat pemain melewati kolom di atas bendera, tidak harus menyentuhnya. Progres tersimpan di `user://save_kardus.json`. Simpanan lama tetap memakai ID untuk keempat potongan awal dan posisi checkpoint yang sama. Upgrade lama berdasarkan hitungan serpihan tidak mengaktifkan jurus secara otomatis.

## Edit karakter dan uji

Visual chibi aktif ada di `scripts/rider_visual.gd`. Ukuran badan dan pose dapat diubah di script itu. Collider terpisah ada di `scenes/player.tscn`. `scripts/player.gd` mengatur input, gerakan, dan pemanggilan pose. Aset karakter lama (model Blender dan frame sprite Rider) sudah dihapus; visual aktif sepenuhnya digambar oleh script.

```bash
godot --headless --path . --editor --import --quit
KARDUS_TEST=1 godot --headless --path .
```

Smoke test memakai file penyimpanan terpisah. Uji mencakup gerak, tangga, koleksi lima bagian, meja rakit, ketiga jurus, penyimpanan, checkpoint, dan pintu keluar.

## Nyawa dan koleksi

Tiga hati dasar masing-masing terdiri dari dua bagian. Setelah kelima bagian kostum dirakit, Rider mendapat lima poin pelindung kardus. Satu hit menghabiskan satu pelindung, lalu setiap hit setelah pelindung habis mengurangi setengah hati. Checkpoint baru dan respawn lewat R atau saat nyawa habis memulihkan nyawa dan pelindung. Pergantian level **tidak** memulihkannya — nyawa dan pelindung terbawa ke level berikutnya. Mengganti elemen tidak memulihkan pelindung.

Jika pelindung terakhir habis, **kostum pecah**: semua bagian hilang dan Rider kembali tanpa senjata. Selama tanpa kostum, jurus tidak bisa dipakai. Bagian pengganti muncul acak di sekitar pemain setiap ±5 detik (maksimal tiga sekaligus) sampai lengkap, lalu kostum pulih otomatis dengan pelindung penuh. Kemunculan bagian berhenti saat boss aktif di arena. Tanpa kostum, satu-satunya serangan adalah **menginjak kepala musuh** — berlaku untuk musuh biasa maupun boss.

Musuh yang butuh lebih dari satu serangan (termasuk mini-boss) kadang menjatuhkan item: **hati** atau **tembakan ganda sementara**. Hati menambah setengah nyawa; jika nyawa penuh, satu nyawa setara dua pelindung sehingga pelindung bertambah 2 (bila kostum ada). Setiap bos menjatuhkan **item langka**: +1 nyawa maksimal (3 → 4 → …) atau tembakan ganda permanen. Hadiah langka hilang saat kostum pecah dan kembali normal setelah kostum dirakit ulang.

Lima ikon kecil menunjukkan dua tangan, dua kaki, dan helm. Ikon redup berarti bagian belum dikumpulkan. Ikon serupa di dunia membantu mengenali bagian yang sedang diambil.

## Kampanye 100 level

| Level | Area | Boss di akhir bab |
|---|---|---|
| 1–10 | Halaman Bengkel | Raja Kardus, darat |
| 11–20 | Hutan Lipatan | Ratu Layang, udara |
| 21–30 | Reruntuhan Kardus | Golem Lipatan, darat |
| 31–40 | Kepulauan Awan | Paus Awan, udara |
| 41–50 | Tebing Selotip | Jawara Selotip, darat |
| 51–60 | Taman Lampion | Ngengat Lampion, udara |
| 61–70 | Tambang Karton | Tikus Tanah Karton, darat |
| 71–80 | Menara Angin | Naga Layang, udara |
| 81–90 | Benteng Lipatan | Ksatria Benteng, darat |
| 91–100 | Puncak Imajinasi | Burung Hantu Imajinasi, udara |

Level 2–100 memakai tata letak deterministik. Bentuk rumah, pohon, reruntuhan, pulau, dan tebing di latar juga diacak berdasarkan nomor level. Awan dan potongan kertas bergerak di kejauhan. Rute reguler punya undakan, lembah, atau tebing. Di tebing, dekati tangga dari tepian dan tahan **W** atau **↑** sampai kaki berada di atas bibir teras. Lepas tombol naik, lalu lompat ke kanan. Tekan **E** setelah melewati pintu untuk lanjut. Setiap level kelipatan lima berujung pada boss. Level 5, 15, 25, dan seterusnya punya rute lebih panjang, checkpoint, dan mini-boss di ujungnya. Boss utama tetap di level 10, 20, sampai 100. Semua boss mengunci pintu sampai kalah. Versi kecil tiap boss dari level 5 sampai 95 muncul di level berikutnya sebagai musuh biasa.


## Cara membaca jurus boss

Mini-boss memiliki **dua lapisan nyawa**, sedangkan boss utama memiliki **tiga**. Bar terpisah di HUD menunjukkan lapisan yang masih utuh. Saat satu lapisan pecah, boss berhenti sebentar lalu menambah pola serangan baru. Pintu terbuka setelah lapisan terakhir habis.

- **Tembakan Bidik.** Bidikan mengikuti hitbox Rider saat boss bersiap. Garis menjadi lebih terang saat arah terkunci. Setelah itu, pindah dari garis untuk menghindar.
- **Rentetan.** Boss menembak menyebar dengan satu proyektil tepat ke pusat bidikan yang terkunci.
- **Gelombang Tanah.** Boss darat menembak sepanjang lantai ke arah Rider. Lompat ke undakan rendah atau pakai Angin untuk melompati jalur gelombang.
- **Hujan Kardus.** Pada fase terakhir, tiga garis vertikal menunjukkan tempat proyektil akan turun. Geser ke luar garis atau berlindung di bawah dek tengah. Dek atas juga membantu menyamakan tinggi untuk menembak boss udara.

Musuh biasa tumbang setelah **2–3 proyektil yang mengenai target**. Titik di atas kepala menunjukkan sisa nyawa. Penjaga Perisai, Kumbang Lipat, dan versi mini perlu tiga tembakan. Box Bot, Pot Bot, Kelinci Pegas, Pari Layang, dan Kometa Kertas perlu dua.

Save lama tetap menyimpan level dan kostum. Checkpoint dari versi kampanye 100 level kembali ke awal level sekali bila posisinya ada di level mini-boss yang sekarang diperpanjang. Save dari sebelum perubahan tata letak vertikal juga mereset checkpoint level 2 ke atas. Kampanye lama yang sudah tamat dilanjutkan dari level 21 atau 26 sesuai versi sebelumnya.

Untuk mencoba mini-boss pertama atau arena terakhir dari `game/` tanpa mengubah save utama:

```bash
KARDUS_PREVIEW_LEVEL=5 godot --path .
KARDUS_PREVIEW_LEVEL=100 godot --path .
```

Uji kampanye memuat 100 level, memakai input untuk menyeberang dan memanjat, menguji 20 arena, serta memeriksa versi mini, penyimpanan, dan perpindahan level. Uji juga mencakup lompatan dengan tombol atas, menunduk di bawah langit-langit, dan damage setengah hati.

```bash
godot --headless --path . --script res://tests/campaign_smoke.gd
godot --headless --path . --script res://tests/recovery_smoke.gd
godot --headless --path . --script res://tests/loot_smoke.gd
godot --headless --path . --script res://tests/portal_smoke.gd
godot --headless --path . --script res://tests/blue_fox_smoke.gd
godot --headless --path . --script res://tests/dragon_smoke.gd
godot --headless --path . --script res://tests/light_smoke.gd
```

Uji pemulihan memastikan lima hit menghancurkan kostum, bagian pengganti muncul, set lengkap memulihkan kostum, dan stomp tetap melukai boss tanpa jurus. Uji loot memastikan konversi hati ke pelindung, hadiah langka/reset, tembakan ganda, dan nyawa terbawa antar level.

Uji pertarungan elemen, proyektil Angin, dan lawan bertanda:

```bash
godot --headless --path . --script res://tests/element_smoke.gd
```

Uji khusus arena, bidikan, fase, dan perlindungan platform:

```bash
godot --headless --path . --script res://tests/boss_combat_smoke.gd
```


## Build Web (Android)

Template ekspor Godot 4.7.2 sudah dipasang di `~/.local/share/godot/export_templates/4.7.2.stable`.

```bash
godot --headless --path . --export-release "Web" build/web/index.html
```

Unggah **isi** `build/web/` ke folder statis di host mana pun, lalu buka di Chrome Android dalam mode lanskap. Kontrol sentuh (D-pad, Jump, dan tombol skill E/J/K/U/C/F/G/V/M1/R) otomatis muncul pada build web. Tidak perlu header COOP/COEP karena build memakai template tanpa thread.
