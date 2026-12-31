# Auto Farm DW3 Online

Bot latar-belakang untuk DW3 Online: mengetuk pola jalan **W-S-A-D** pendek untuk
memicu encounter, menyelesaikan pertarungan dengan **serangan biasa + 2 skill**,
dan meminum **Power Charge** saat HP rendah. Berjalan **tanpa merebut fokus atau
cursor** — Anda tetap bisa bekerja di aplikasi lain.

Terpisah penuh dari auto-battle VIP. Tombol `O` tidak pernah dipakai.

> Gunakan dengan risiko sendiri. Bot mengirim input keyboard tiruan ke jendela
> game; pelanggaran aturan game dapat berujung ban. Proyek ini tidak berafiliasi
> dengan Digitalna / DW3 Online.

## Unduh

Halaman **[Releases](https://github.com/VorElze/dw3-auto-farm/releases)** berisi
semua versi, lengkap dengan riwayat perubahannya. Setiap rilis punya dua berkas:

| Berkas | Isi |
|---|---|
| `dw3-farm-gui.exe` | Aplikasi portable satu file — klik dua kali, GUI + skrip bot + ikon sudah di dalam. Ini yang dipakai pemakai biasa. |
| `dw3-auto-farm-vX.Y.zip` | Paket lengkap: exe, `dw3-farm.ps1`, launcher `.cmd`, README, ikon, dan sumber GUI. Untuk yang mau lihat/ubah kode. |

Versi terbaru selalu ditandai **Latest**. Versi lama tetap bisa diunduh, jadi
kalau ada update yang bermasalah cukup ambil rilis sebelumnya.

## Versi

Versi terbaru: **[`v2.47`](https://github.com/VorElze/dw3-auto-farm/releases/tag/v2.47)** -
**mode Oasis**: memancing khusus di danau Mobius Desert. Saat `Casts: 0` muncul di bar minigame, bot memakai panah untuk pindah ke map paling atas lalu kembali ke map oasis dan danau berikon kail, memakai otomatis item **Repel (1 h)** saat timer habis, dan langsung **Kabur** bila bertemu **Plesiomon**. Semua perubahan v2.44 (mode Trade), v2.45 (auto-update GUI), dan v2.46 (prioritas target battle) ikut disinkronkan.

Versi **stabil** saat ini: **[`v2.46`](https://github.com/VorElze/dw3-auto-farm/releases/tag/v2.46)** -
**prioritas target battle** di atas mode **Trade** v2.44 dan **auto-update GUI** v2.45.

Banner saat start dan baris `done` di akhir log selalu mencetak versi skrip,
jadi mudah memastikan file mana yang sedang jalan. Setiap versi yang dinyatakan
stabil punya tag sendiri (`stable-v2.41`, `stable-v2.43`, `stable-v2.44`,
`stable-v2.45`, `stable-v2.46`); tag stable tidak pernah dihapus atau dipindah, jadi versi
stabil lama tetap bisa diambil dengan `git checkout stable-v2.41` sedangkan
versi stabil saat ini `git checkout stable-v2.46`. Tag lama `stable` tetap
menunjuk v2.41. Versi lain bisa diambil dengan `git checkout v2.0` atau dari
halaman **[Releases](https://github.com/VorElze/dw3-auto-farm/releases)**.

### Riwayat rilis

| Versi | Sorotan |
|---|---|
| `v2.47` | **Mode Oasis** (`-Oasis`, menu `OASIS` di GUI, tombol `5`): memancing khusus di danau Mobius Desert, adaptasi mode mancing yang ada. Saat bar minigame menunjukkan `Casts: 0`, bot berhenti memancing lalu menekan panah untuk pindah ke map paling atas (`MOBIUS DESERT`, `64 steps to go`) dan kembali ke map oasis (`69 steps to the exit`) lalu ke danau berikon kail untuk memancing lagi; lokasi dibaca dari sidik piksel air minimap. Item **Repel (1 h)** di tas dicari lewat ikon + panel judul/keterangan lalu dipakai otomatis (satu `Z`) saat timer di atas-tengah layar tidak aktif; heal tetap berjalan seperti biasa. Bila nama musuh **Plesiomon** terbaca di battle, bot langsung memilih **Kabur** dan mengulang sampai berhasil (maks 8 percobaan), tidak pernah menyerang. Log `logs\oasis-*.log` (`oasis_repel_*`, `oasis_casts0`, `oasis_nav_*`, `oasis_step`, `flee`). |
| `v2.46` | **Prioritas target battle**: saat ada lebih dari satu musuh, bot membaca `EnemyCount` dari bingkai emas HUD kanan atas dan `TargetHint` di atas tombol Attack/skill (merah `Disadvantage` = 1, hijau `Advantage` = 2). Selama merah, bot menekan tombol **Down** (`VK 0x28`, scan `0x50`, extended) untuk memutar target sampai hijau, maksimal `jumlah musuh - 1` percobaan, lalu menyerang seperti biasa; reset saat hijau, satu musuh, battle baru, dan setelah `Z`. Tidak ada hint = serang seperti biasa. Semua perubahan v2.44 (mode Trade) dan v2.45 (auto-update GUI) sudah sinkron. |
| `v2.45` | **Auto-update GUI**: saat `dw3-farm-gui.exe` dibuka, GUI membaca daftar rilis GitHub dan memilih rilis non-draft/non-prerelease berjudul `(stable)` dengan versi tertinggi yang lebih baru. Aset `dw3-farm-gui.exe` diunduh (`curl.exe` bawaan Windows, cadangan `HttpWebRequest`), diverifikasi ukuran + header PE + SHA-256 `digest` GitHub, lalu helper PowerShell menunggu proses lama keluar, mengganti exe, dan menjalankan ulang exe baru. Offline/rate-limit dilewati tanpa mengganggu. Jika `dw3-farm.ps1` eksternal lebih lama dari versi GUI, exe memakai skrip tertanam agar tidak menimpa pembaruan. |
| `v2.44` | Mode **Trade** (`-Trade N`): menu `TRADE` di GUI menampilkan pilihan jumlah jual `+1`, `+5`, `+10`, `+50`, `+100`, `+1000`. Setelah dipilih lalu Enter/OK, bot mengirim tombol **panah kanan** (`VK 0x27`, scan `0x4D`, extended) ke jendela DW3 Online sebanyak N kali dengan jeda ~105 ms, sama seperti menekan tombol `+` pada stepper `Banyak` di pasar tab **Jual** (satu tekan = satu item). Tidak memakai mouse/klik, tidak mengirim Z/Enter, dan berhenti sendiri setelah N tekan; kemajuan dicatat tiap 25 tekan di `logs\trade-*.log`. |
| `v2.43` | Perbaikan **Farming 3Lure** tidak membaca/memakai Triple Lure: pada jendela berlebar ganjil geometri grid dan panel kanan tas bergeser 1 px (`best=223`, di bawah ambang 60%), sehingga item di posisi mana pun tidak terdeteksi. Offset tas kini dibulatkan floor dan pencocokan ikon + panel kanan mencoba pergeseran 1 px; posisi ikon tetap dicari di seluruh grid 10x6 dan judul + keterangan panel harus cocok sebelum `Z`. Percobaan buka tas saat transisi encounter diulang 5 detik kemudian. |
| `v2.42` | Mode **Farming 3Lure**: farm `A`-`D` seperti biasa plus pemakaian otomatis `Triple Lure (1h)` dari inventory hanya saat timer durasi di atas-tengah layar sudah tidak aktif. Selama timer aktif tas tidak dibuka. Ikon Triple Lure dicari di seluruh grid 10x6 (posisinya boleh berubah), sorotan slot dibaca dari bingkai cyan, judul dan keterangan di panel kanan dicocokkan sebelum satu kali `Z`; kursor dikembalikan ke slot 1 sebelum tas ditutup. Jeda 60 detik / 5 menit mencegah spam dan heal tetap aman. Geometri panel tas kini mengikuti ukuran jendela (PrintWindow/BitBlt). |
| `v2.41` | **Stable.** Saat DS habis atau skill ditolak, bot membaca bingkai sorot slot di bar aksi (7 atau 9 slot) lalu menggeser kursor ke kiri melewati skill sampai serangan biasa; tidak pernah mengarah ke Tukar/devolve/Kabur. Geometri bar memakai toleransi tan ketat agar latar gurun tidak dikira bar. Berlaku di battle farm dan mancing. |
| `v2.40` | Partner yang kena Bisu/silence terdeteksi dari slot skill yang redup di bar aksi (7 atau 9 slot): bot hanya menekan serangan biasa, tidak menggeser/mengulang skill, tidak devolve, dan menangani frame gelap dengan serangan biasa. Skill kembali normal setelah slot menyala. |
| `v2.39` | Skill tidak lagi turun ke serangan biasa saat bacaan DS telat: penurunan HP musuh ikut dihitung sebagai skill terpakai, dan bacaan diulang sampai ~2,5 detik. |
| `v2.38` | Heal membaca baris HP berwarna merah (HP rendah) di daftar `PAKAI KE SIAPA?`, jadi semua digimon yang belum hijau ikut diheal dan satu baris bermasalah tidak menghentikan baris lain. |
| `v2.37` | Hotkey global `F9` untuk mulai / hentikan bot, tetap bekerja walau GUI tidak fokus. |
| `v2.36` | Auto-farm cukup bolak-balik `A`-`D` di lokasi awal, tanpa `W`/`S`. |
| `v2.35` | Baris HP kuning yang disorot ikut terbaca; heal semua digimon sampai hijau penuh. |
| `v2.34` | Heal seluruh daftar `PAKAI KE SIAPA?` (bukan cuma baris teratas); stok habis terdeteksi. |
| `v2.33` | Heal benar-benar memakai item; panel `MENANG` terdeteksi di lebih banyak party. |
| `v2.32` | Kabur langsung di HP <20%; heal berhenti setelah `noop`; swap tercatat; jam beku tahan fluktuasi bar HP. |
| `v2.31` | Kabur gagal tidak final; `MENANG` dikenali di GuSlinger/Central Park; skill target-mode lepas lewat `Left`+`Z`. |
| `v2.30` | Battle Snow Mountain (command bar biru) dikenali dari baris hint + HUD musuh. |
| `v2.29` | Tas tidak lagi disangka panel MENU; dialog `USE ON WHOM?` ditutup dengan benar. |
| `v2.28` | Tebing Shell Beach tidak lagi dianggap battle; giliran wajib membawa HUD musuh. |
| `v2.27` | Lapangan bergaris emas tidak diserang; battle tidak ditinggal `Kabur` di detik ke-40. |
| `v2.26` | `Enter` dihapus dari semua aksi; konfirmasi giliran pakai `Z` (Enter membuka kotak chat). |
| `v2.25` | Bar HP terbaca benar (isi kuning tidak dibuang); Power Charge diminum saat HP rendah. |
| `v2.24` | Konfirmasi giliran sempat lewat `Enter`; label aksi diukur dari piksel glyph tan (diganti `Z` di v2.26). |
| `v2.23` | Panel MENU dideteksi dari baris sorot coklat; tidak lagi menembak `Esc` buta. |
| `v2.22` | DS terbaca benar; isi bar EXP tidak lagi dianggap DS; DS kosong boleh terbaca 1 px. |
| `v2.21` | Peta kosong tidak diserang; kerangka bar perintah diukur sebagai satu garis emas. |
| `v2.20` | Battle tanpa label tidak lagi dianggap lapangan; jalur panel ikut tangga macet. |
| `v2.19` | Tangga macet tidak pernah habis; rung 20/40/60/80 dtk + reset frame tiap 180 dtk. |
| `v2.18` | Patch skill v2.16 dikembalikan tanpa freeze. |
| `v2.17` | v2.16 ditarik; kembali ke v2.15 plus perbaikan gerbang wide plate dan anti-freeze. |
| `v2.16` | Ditarik di v2.17: percobaan menghentikan devolve dan menyerah pada skill. |
| `v2.15` | Heal benar-benar menyembuhkan: dialog target diverifikasi, item dipakai, HP dicek ulang. |
| `v2.14` | Lantai pucat tidak lagi dianggap layar MENANG; tekan `Z` cepat hanya saat bar HP tak terbaca. |
| `v2.13` | Kotak chat tidak lagi mencuri tombol; label aksi + bingkai emas wajib untuk giliran battle. |
| `v2.12` | Macet saat partner bisu diatasi; probe ulang skill setelah 8 basic attack. |
| `v2.11` | Gerbang fokus palsu dihapus; jam anti-macet pakai detik nyata (20/40/60/80 dtk). |
| `v2.9` | Bar diukur dari cluster warna terpanjang; zona hijau/abu/kuning diterima; `Space` ditekan ulang (maks 4x). |
| `v2.8` | Bar mancing dicari di seluruh layar; syarat blok lavender dihapus; cast dicoba ulang tiap 25 dtk. |
| `v2.7` | Bar timing dikenali dari rangka biru + blok lavender + zona hijau; `Space` hanya di zona hijau. |
| `v2.6` | Layar `MENANG!` langsung ditutup: panel `X`/`Z`/`X`/`I` bergiliran per langkah. |
| `v2.5` | `HENTIKAN BOT` melepas semua tombol; karakter langsung berhenti. |
| `v2.4` | GUI bertema Digimon World 3: navy, cyan, tombol emas, meter HP/DS, ikon taskbar, log di `logs\`. |
| `v2.3` | GUI portable `dw3-farm-gui.exe`: mulai farm/mancing, stop, atur tap dan durasi. |
| `v2.2` | Tap field pendek 150 ms bergantian supaya karakter bergoyang di tempat. |
| `v2.1` | Durasi tanpa batas (`-Seconds 0`), frame gelap tidak dianggap minimize, jendela game dicari ulang. |
| `v2.0` | Mode mancing + kabur otomatis saat HP <30% di dalam battle. |
| `v1.0` | Farm saja: WASD, serangan biasa + 2 skill, Power Charge. |

Rilis dan aturan update (tag + GitHub Release, wajib untuk semua PC) ada di
[`docs/RELEASE.md`](docs/RELEASE.md) dan [`AGENTS.md`](AGENTS.md).

## Pakai di PC lain

Bot **tidak perlu** berada di folder game. Ia menemukan jendela berdasarkan
judul `DW3 Online`, jadi bisa dijalankan dari mana saja.

1. Clone repo ini di PC mana pun yang punya Windows + PowerShell:
   ```
   git clone https://github.com/VorElze/dw3-auto-farm.git
   cd dw3-auto-farm
   ```
2. Buka game, login, berdiri di area farm (misal *Divermon Lake*).
3. Jalankan (klik dua kali `start-farm.cmd`, atau lewat cmd):
   ```
   start-farm.cmd          :: jalan terus sampai Ctrl+C
   start-farm.cmd 120      :: hanya 120 menit
   ```
4. Biarkan jendela hitam tetap terbuka. `Ctrl+C` untuk berhenti.
5. Baris terakhir menampilkan ringkasan; detail ada di `logs\farm-*.log`.

Tidak ada dependensi yang perlu dipasang — cukup PowerShell bawaan Windows.

## GUI (`dw3-farm-gui.exe`)

Tidak perlu jendela hitam atau `.cmd`: jalankan **`dw3-farm-gui.exe`** (klik dua
kali). Jendelanya dibuat seperti terminal Digivice DW3 — panel navy dengan aksen
sirkuit cyan, tombol aksi emas, meter HP/DS bersegmen, dan log aktivitas yang
mengikuti bot baris demi baris:

![GUI v2.37 saat bot berjalan](docs/gui-running.png)

Isinya:

- **MULAI FARM / MULAI MANCING / MULAI 3LURE** — satu tombol besar; berubah jadi **HENTIKAN
  BOT** (merah) selama bot jalan, sama seperti menutup jendela bot
- **F9** — hotkey global mulai / hentikan bot, bekerja walau GUI tidak fokus
  (misalnya saat game aktif). **Enter** juga toggle saat GUI fokus
- **FARM / MANCING / 3LURE / TRADE** — pilih mode sebelum start (segmented control,
  tombol angka `1`/`2`/`3`/`4`)
- **TRADE** — menu khusus jual item: setelah `TRADE` dipilih (atau tekan `4`),
  muncul pilihan jumlah jual `+1` / `+5` / `+10` / `+50` / `+100` / `+1000`.
  Buka dulu pasar DW3 di tab **Jual** dengan item terpilih, pilih jumlah, lalu
  tekan **Enter / OK** (tombol besar bertuliskan `TAMBAH ITEM +N`): bot mengirim
  panah kanan sebanyak N kali sehingga stepper `Banyak` bertambah N item, sama
  seperti tombol `+`. Tidak ada klik mouse dan tidak ada Z/Enter yang dikirim ke
  game; bot berhenti sendiri setelah N tekan (log `logs\trade-*.log`).
- **TAP JALAN** — slider 40–400 ms, default 150
- **DURASI** — stepper menit, `∞` = tanpa batas
- **LOG AKTIVITAS** — keluaran bot (HP/DS, aksi, battle, heal) plus baris
  "masih berjalan" tiap 15 detik kalau bot sedang sepi
- **FOLDER LOG** — membuka `logs\` di Explorer
- **Auto-update** — saat GUI dibuka, rilis GitHub berjudul `(stable)` terbaru
  dicek di latar belakang. Jika lebih baru, exe baru diunduh dan diverifikasi
  (ukuran, PE, SHA-256), dipasang setelah proses lama keluar, lalu GUI baru
  dijalankan ulang otomatis. Bila offline atau sudah versi terbaru, GUI jalan
  normal tanpa menunggu. Kalau bot sudah mulai sebelum unduhan selesai, update
  tidak memutus bot: GUI meminta dibuka ulang nanti.
- Timer sesi, indikator `GAME TERHUBUNG`, dan jumlah aksi/encounter di kartu status

Catatan:

- GUI dan `dw3-farm.ps1` harus satu folder. Kalau `dw3-farm.ps1` di sebelah exe
  versinya sama atau lebih baru dari GUI, file itu yang dipakai (jadi update
  skrip tidak perlu build ulang); kalau tidak ada atau lebih lama (misal sisa
  zip lama setelah exe auto-update), exe memakai salinan skrip yang ditanam di
  dalamnya.
- GUI menolak start kalau masih ada bot lain yang jalan (dua bot = slot perintah
  meleset).
- Menutup GUI saat bot masih jalan akan menanyakan dulu, lalu mematikan bot.
- Pengaturan tap & durasi disimpan di `dw3-gui.ini` (dibuat otomatis).
- Ikon taskbar memakai lambang DW3 sendiri (hexagon + diamond cyan), bukan ikon
  generik Windows.
- **HENTIKAN BOT = karakter langsung berhenti.** Bot memegang tombol arah 150 ms
  per tap, jadi mematikan prosesnya di tengah tap bisa meninggalkan tombol
  "tertahan" dan karakter jalan sendiri (dulu hanya hilang kalau game
  di-minimize). Sejak v2.5 GUI mengirim key-up untuk seluruh tombol bot (WASD,
  X, Z, I, Space, panah, Esc) tepat setelah bot dimatikan — termasuk saat
  menutup jendela lewat dialog konfirmasi atau kalau bot mati sendiri. Enter
  tidak ada di daftar itu sejak v2.26: bot tidak pernah menekannya.
- Build ulang exe: `build-gui.cmd` (butuh `csc.exe` .NET Framework 4 bawaan
  Windows, tidak perlu install apa pun).

## Tanpa batas waktu

Klik dua kali `start-farm.cmd` = **tanpa batas waktu**; bot baru berhenti kalau
jendela bot ditutup atau `Ctrl+C`. Versi lama berhenti sendiri setelah 60 menit
(itu timer, bukan crash). Batas waktu opsional tetap bisa:

```
start-farm.cmd 120            :: farm 120 menit
start-farm-fish.cmd 480       :: farm + mancing 8 jam
start-farm.cmd 0              :: tanpa batas (sama seperti tanpa angka)
dw3-farm.ps1 -Seconds 0       :: langsung ke mesin bot, tanpa batas
```

Kalau game ditutup lalu dibuka lagi saat bot jalan, bot mencari ulang jendela
`DW3 Online` sendiri (~4 detik) dan lanjut, tidak diam selamanya.

## Mode mancing (`start-farm-fish.cmd`)

1. Jalan manual sampai berdiri di **tepi air / dermaga**, sampai ikon **kail**
   (biru pucat bergaris putih, bergoyang di atas digimon) benar-benar muncul.
   Kalau ikon itu belum ada, minigame tidak akan jalan dan bot tidak memaksa.
2. Jalankan:
   ```
   start-farm-fish.cmd          :: jalan terus sampai Ctrl+C
   start-farm-fish.cmd 120      :: hanya 120 menit
   ```
3. Bot **menahan posisi** di titik itu (tidak mengembara; hanya geser `W`/`S`
   150 ms tiap 8 detik supaya sesi tidak idle) lalu memantau ikon kail:
   - ikon kail terlihat → `Space` (lempar kail)
   - bar **"Lemparkan"** muncul → `Space` **hanya** saat kursor putih berada di
     **zona hijau**, dan harus dua frame berturut-turut karena gambar tertinggal
     1–2 frame dari kenyataan
   - pertarungan hasil pancingan diselesaikan seperti mode farm biasa
   - satu lemparan = satu tekanan (jeda 2,5 detik) supaya tidak menekan dua kali
     dan membuka ulang minigame
4. Ringkasan menampilkan `fish_casts` (lemparan) dan `fish_reels` (tekanan).

Deteksi ikon kail memakai bentuk, bukan posisi: kail dicari di seluruh area
permainan sebagai gumpalan biru-pucat/putih seukuran ikon (≈63×81 px pada lebar
1300) yang berisi aksen biru menyala. Sprite digimon biru berukuran jauh lebih
kecil dan tidak punya aksen itu, jadi tidak salah dikenali.

## Mode Farming 3Lure

Pilih **3LURE** di GUI (atau jalankan `dw3-farm.ps1 -Lure`; `-Lure` diabaikan
bila `-Fish` dipakai). Bot tetap farm `A`-`D` seperti mode FARM, ditambah
pemakaian `Triple Lure (1h)` dari inventory:

1. Timer durasi `Triple Lure` di bagian **atas-tengah** layar dibaca tiap frame
   field. Selama timer masih aktif, tas **tidak dibuka** dan item tidak dipakai.
2. Dua frame field berturut-turut tanpa timer → tas dibuka, timer dicek ulang
   dalam bentuk redupnya di bawah panel tas (masih aktif = tas ditutup tanpa `Z`).
3. Ikon Triple Lure dicari di seluruh grid 10×6 tas, jadi posisinya boleh
   berubah-ubah. Sorotan slot dibaca dari bingkai cyan, kursor dipindah dengan
   tombol panah dan diverifikasi tiap langkah.
4. Sebelum `Z`, judul (`Triple Lure (1 h)`) dan keterangan di panel kanan ikut
   dicocokkan. Satu `Z` hanya dikirim bila ikon, sorotan, dan panel kanan
   semuanya cocok.
5. Kursor dikembalikan ke slot 1 (item HP) lalu tas ditutup; setelah itu timer
   field dicek dan harus terlihat aktif. Gagal/ragu = jeda 5 menit, salah panel
   = tanpa `Z`, jadi item tidak di-spam. Item hanya diambil dari inventory.

## Ukuran jendela (tidak dipatok 1300x815)

Bot mengukur sendiri jendela game setiap kali mengambil gambar:

- Panel HP/DS — menempel kiri-atas, tidak ikut di-scale game
- Judul peta — menempel tepi kanan
- Bar perintah — di tengah, menempel dasar area gambar
- Panel dialog — di tengah area gambar

Jadi ukuran/DPI layar lain tidak perlu disetel ulang. Yang perlu: **jendela game
jangan diubah ukurannya saat bot berjalan** (koordinat diukur ulang tiap frame,
tetapi game sendiri bisa salah gambar bila di-resize di tengah pertarungan).

Terbukti berjalan di **1300x815, 1616x939, 1067x718, dan 1015x641**. Pada jendela
1000x1100 game tidak menggambar bar perintah sama sekali (cacat UI game), jadi
ukuran itu tidak bisa dipakai. Panel HP/DS dan bar perintah diukur dari tinggi
area gambar; judul peta dan panel dialog dari lebar/tepi.

## Syarat

- Jendela game **jangan di-minimize** (kalau minimize, gambar jadi hitam). Bot
  mendeteksi ini, mencoba memunculkan jendela tanpa merebut fokus, dan berhenti
  mengirim tombol selama buta.
- Jangan menekan tombol saat bot jalan. Input keyboard asli akan bercampur
  dengan input bot.
- **Jalankan hanya satu bot.** Dua bot sekaligus sama-sama mengirim `X`/`Right`/
  `Z`, jadi slot perintah meleset ke Tukar/Kabur dan digimon berganti-ganti tanpa
  kendali. Tutup dulu jendela bot lama.

## Yang dilakukan bot

- **Field** (bar perintah tidak ada): tap pendek `W,S,A,D` masing-masing **150 ms**
  (bisa disetel `-StepMs 40..400`). Urutannya W→S→A→D sehingga tiap tap langsung
  dibalas arah lawannya: karakter bergoyang di tempat, maksimal ~1 langkah dari
  titik start, tidak berjalan jauh dan tidak masuk portal. Versi lama menahan
  700 ms per leg, cukup untuk menyeberang map.
  Di mode mancing: tahan posisi dan pantau ikon kail.
- **Battle** (bar perintah ada): tiap giliran HP/DS dibaca dulu, baru memilih
  aksi:
  - HP di bawah batas aman → basic saja (biar selamat tanpa DS)
  - DS ≥ 20% → V-Breath Arrow (45 DS)
  - DS ≥ 10% → Hammer Punch (25 DS)
  - selain itu → Serang (basic)
- **Pemilihan slot dengan menghitung, bukan mencocokkan lebar teks.** `X`
  mengembalikan kursor ke slot 1, lalu paling banyak dua kali `Right` untuk
  mencapai skill. Tukar/Kabur baru tercapai setelah enam `Right`, jadi tidak
  mungkin kepilih. Tombol `Left` **tidak pernah** ditekan: dari slot 1, `Left`
  membungkus langsung ke Kabur (penyebab bot lama kabur dari pertarungan).
- **HP < 55% di luar battle**: `I` (tas) → `Z` (pilih Power Charge) → `Z` (pakai
  ke digimon utama) → `X`/`I` sampai tas tertutup. HP sesudah dibaca ulang
  beberapa kali (bar bisa telat satu-dua frame). Terbukti +500 HP.
- **HP < 30% di dalam battle**: bot **kabur** (`X`, 6× `Right`, `Z`) alih-alih
  melanjutkan. Mati dikenai biaya BIT dan memaksa ganti digimon, jadi kabur
  selalu lebih murah. Terbukti pada uji 14:59 (HP 20% → keluar battle → memancing
  lagi).
- **Panel MENANG / level-up**: `Z` untuk lanjut.
- **Layar tak dikenal** (tas/dialog/panel): tombol diputar `X, I, X, Z`. `X`
  membatalkan dialog, `I` menutup tas, dan `Z` selalu didahului `X` sehingga `Z`
  tidak pernah mengonfirmasi dialog kedua.

## Catatan DS

DS hanya dipakai untuk skill dan **tidak pulih sendiri di lapangan** (diuji diam
45 detik: HP/DS tidak naik). DS pulih saat level-up atau saat digimon berganti.
Jadi setelah DS habis bot otomatis main serangan biasa sampai DS terisi lagi.
Ini aturan game, bukan bug.

## Catatan item di dalam battle

Slot 6 (Item) di dalam battle memang ada dan berisi "Super Charge +1000 HP",
**tetapi bot tidak memakainya otomatis**. Nama item berwarna tan (bukan putih)
dan tidak bisa diverifikasi mesin tanpa OCR; salah konfirmasi bisa membuang item
langka. Penyembuhan tetap lewat Power Charge di luar battle.

## Batasan

- Ramuan hanya bekerja di luar battle. Di dalam battle bot tidak bisa
  menyembuhkan, jadi HP bisa turun tajam kalau pertarungan panjang. Mati dikenai
  biaya BIT.
- Stok Power Charge terbatas; bot tidak berbelanja.
- Angka BIT/EXP tidak dibaca dari layar (hanya HP/DS), jadi ringkasan tidak
  memuat pendapatan BIT.

## File

| File | Fungsi |
|---|---|
| `dw3-farm-gui.exe` | GUI portable: Mulai Farm/Mancing/3Lure, Stop, pengaturan tap, aktivitas bot |
| `dw3-farm.ico` | ikon jendela + taskbar (hexagon DW3), ikut ditanam ke exe |
| `dw3-farm.ps1` | mesin bot (mode farm, mancing, 3Lure) |
| `start-farm.cmd` | peluncur farm (klik dua kali = tanpa batas, `start-farm.cmd 120` = 120 menit) |
| `start-farm-fish.cmd` | peluncur farm + mancing (klik dua kali = tanpa batas) |
| `logs/farm-*.log` | catatan tiap aksi: waktu, hp, ds, panjang nama aksi, hp/ds sesudah aksi |
| `logs/fish-*.log` | catatan sama untuk mode mancing |
| `logs/lure-*.log` | catatan mode 3Lure: `lure_check`, `lure_use`, `lure_ok`, `lure_fail`/`lure_nopanel` |
| `gui/Dw3FarmGui.cs` | sumber GUI (C# WinForms) |
| `build-gui.cmd` | kompilasi ulang `dw3-farm-gui.exe` |
| `docs/gui-*.png` | tangkapan layar GUI untuk README |
