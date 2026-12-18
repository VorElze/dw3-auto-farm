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

Banner saat start dan baris `done` di akhir log mencetak versi, jadi Anda selalu
tahu file mana yang benar-benar jalan:

```
dw3-auto-farm v2.1  mode=FISH (diam di tepi air, cast otomatis)  durasi=tanpa batas (Ctrl+C untuk berhenti)
done ver=2.1 window=1025px ... fish_casts=6 fish_reels=6
```

| Tag | Isi |
|---|---|
| `v1.0` | Farm saja: WASD, serangan biasa + 2 skill, Power Charge. Belum ada mancing, belum ada kabur. |
| `v2.0` | Tambah mode mancing (deteksi kail siang/malam, tekan Space di zona hijau) dan kabur otomatis saat HP < 30% di dalam battle. |
| `v2.1` | Launcher jalan **tanpa batas waktu** (`-Seconds 0`), frame gelap (transisi battle) tidak lagi disalahartikan sebagai jendela minimize, dan handle jendela dicari ulang kalau game ditutup/dibuka. |
| `v2.2` | Jalan di field jadi tap pendek 150 ms (W→S→A→D) supaya karakter bergoyang di tempat, tidak berjalan jauh/masuk portal. Bisa disetel dengan `-StepMs`. |
| `v2.3` | GUI portable `dw3-farm-gui.exe`: tombol Mulai Farm / Mulai Mancing / Stop, pengaturan tap & durasi, dan aktivitas bot, tanpa `.cmd`. |
| `v2.4` | GUI dirombak jadi terminal bertema Digimon World 3: panel holo navy, aksen sirkuit cyan, tombol emas, meter HP/DS bersegmen, log aktivitas hidup, ikon taskbar sendiri, dan semua log bot pindah ke `logs\`. |
| `v2.5` | Stop benar-benar melepas tombol: saat bot dimatikan GUI mengirim key-up untuk semua tombol yang dipakai bot, jadi karakter tidak lagi jalan sendiri setelah **HENTIKAN BOT**. |
| `v2.6` | Bot tidak lagi tertahan di layar **MENANG!**: tombol panel sekarang bergiliran X, Z, X, I dihitung per langkah (bukan per "frame identik"), jadi layar selesai langsung ditutup kurang dari 2 detik. Dulu animasi angka BIT/EXP membuat deteksi frame-identik tidak pernah cocok, sehingga hanya X yang tertekan terus. |
| `v2.7` | Mode mancing benar-benar memancing: bar timing dikenali dari rangka biru + blok lavender + zona hijau (layar battle tidak lagi disalahartikan sebagai bar), Space ditekan **hanya saat kursor ada di zona hijau** dengan lebar zona minimal, cast menunggu gigitan sampai 20 detik tanpa menekan ulang, dan setelah kena bar dipantau sampai tertutup supaya tidak tertekan dua kali. |
| `v2.8` | Bar mancing sekarang dicari di **seluruh layar**, bukan hanya jalur tengah: bar digambar mengikuti posisi karakter, jadi kalau karakter berdiri di tepi kanan/kiri air, bar lama tidak terdeteksi dan bot berhenti dengan tulisan *fish no hook* padahal bar ada di layar. Syarat blok lavender juga dihapus (tidak semua cast punya blok itu); bar kini cukup dikenali dari rangka biru + trim cyan + zona hijau + kursor putih/abu. Rentang tinggi diperlebar, dan kalau ikon kail tertutup HUD, bot tetap cast ulang tiap 25 detik. |
| `v2.9` | Bar mancing tidak lagi "hilang": lebar bar diukur dari **cluster warna widget** terpanjang, jadi UI biru lain di baris yang sama tidak lagi membuat bar ditolak, dan baris yang dipakai adalah baris isi (bukan garis tepi). Zona tangkapan tidak hanya hijau: kursor boleh berhenti di zona **hijau, abu-abu, atau kuning** (terukur: hijau dan kuning sama-sama memulai battle), lavender tetap dianggap zona mati. Bot juga **menekan Space berulang (maksimal 4×) selama bar masih terbuka**, karena satu ikan sering butuh dua tekan; tekan pertama di ujung kiri bar dilewati supaya tidak terlalu dini. Setelah bar tutup, cast berikutnya hanya menunggu 2 detik (bukan 20 detik), jadi ikan yang lepas tidak membuat bot diam lama. Log reel menulis `zone=`, `run=`, `bar=`, dan `try=` supaya mudah diperiksa. |
| `v2.10` | Berhenti **macet berjam-jam di layar mati**. Akar masalahnya: nama map di sudut kanan atas ikut terbaca saat battle, bot mengira sudah kembali ke field, lalu menekan **I** di tengah pertarungan; tas terbuka menutupi battle, label aksi di bawahnya masih terbaca "siap", dan bot menekan X/Z ke layar itu **19.652 kali (6 jam 40 menit) tanpa ada yang berubah**. Sekarang field hanya dipercaya kalau dua frame berturut-turut sepakat dan tidak ada label aksi, tombol **I tidak pernah dikirim kalau grid item tidak terlihat**, setiap heal yang gagal selalu menutup panel yang sempat terbuka, satu tekan **Z tambahan** dikirim kalau satu giliran tidak mengubah apa pun (konfirmasi yang tertelan saat menu partner masih beranimasi), dan pengawas macet menutup semua panel lalu menyegarkan jendela setelah 240 detik tanpa perubahan (bisa disetel dengan `-StallSeconds`). Kabur otomatis juga dicoba ulang setiap 6 giliran selama HP masih di bawah 30%, dan skill hanya dihitung "terpakai" kalau bar DS benar-benar turun minimal 3%, jadi slot abu-abu tidak lagi ditekan terus. |
| `v2.11` | Partner akhirnya **memakai skill, bukan basic attack terus**. Giliran dimulai dari skill terkuat (slot 3, V-Breath), dicoba dua kali; kalau dua giliran itu tidak menurunkan bar DS sama sekali, bot bergeser satu slot ke kiri (slot 2, Hammer Punch) dan mencoba dua kali juga. Basic attack hanya dipakai kalau semua skill sudah habis dicoba atau bar DS memang tidak cukup membayar satu skill. Slot yang DS-nya kurang tidak pernah ditekan (slot 3 butuh 17% bar, slot 2 butuh 7%), dan kalau bar DS terbaca naik lagi sesudah istirahat, bot kembali ke skill terkuat. Urutan slot bisa diatur dengan `-SkillSlots "3,2"` dan jumlah percobaan dengan `-SkillTries 2`. Battle yang dimulai dari cast mancing memakai aturan giliran yang sama. |
| `v2.12` | Berhenti **macet saat partner kena bisu**. Kalau skill ditolak, game memasang dialog dan hint-nya sendiri menulis `Panah pilih  2/Enter konfirmasi`, jadi tombol **Z saja ditelan** — bot lama menekan Z terus, frame tidak pernah berubah, dan giliran menggantung sampai ditekan manual. Sekarang konfirmasi berlapis: percobaan 1–2 kirim Z, percobaan 3–4 kirim Z lalu **Enter**, percobaan 5+ kirim Z, Enter, lalu **2**; penghitung percobaan tidak lagi di-reset tiap empat detik, yang dulu membuat bot berputar di level 1 selamanya. Eskalasi macet 20/40/60/80 detik (lepas tombol hantu, Tukar digimon, Kabur, siklus panel) juga memakai tangga konfirmasi itu, jadi menggantikan pengawas 240 detik. Sesudah **8 basic attack berturut-turut** bot mencoba lagi skill terkuat (`skill_reprobe`), sehingga status bisu yang sudah habis langsung terpakai lagi dan bukan basic attack sepanjang sisa pertarungan. Enter/`2` hanya dikirim di dalam battle, tidak pernah di field, supaya kotak chat tidak terbuka. Battle dari cast mancing memakai jalur yang sama. |
| `v2.13` | Berhenti **macet karena kotak chat mencuri tombol**. Kotak chat di kanan bawah ternyata bisa memegang fokus keyboard, dan selama fokus itu setiap tombol bot masuk ke dalam kotak, bukan ke game: di klien asli tombol jalan bot muncul sebagai `adwsadwsadws...` di kotak sementara karakter tidak bergerak, dan di battle HP/DS tidak pernah berubah lagi. Itu bentuk log `farm-092849.log`: 92 detik di frame battle (label 122), **HP 84 / DS 64 beku**, 24 giliran tercatat dan **0 skill terpakai**. Enter yang membuka fokus itu (terukur di klien: Enter `0 -> 304`, Z dan `2` tetap 0), jadi urutan konfirmasi sekarang **Z, lalu 2, lalu Enter**, dan setelah Enter kotak langsung ditutup dengan Esc; loop utama juga mengirim **Esc sebelum tombol lain** kalau kotak terdeteksi berisi teks. Pengukur macet sekarang memakai **HP\|DS saja** - lebar label berubah-ubah (101/112/122/132 pada layar yang sama) dan dulu me-reset timer, sehingga tangga 20/40/60/80 detik tidak pernah jalan; label aksi harus **minimal 20 px** supaya field (5 px) tidak dikira battle; **satu frame field sudah cukup** untuk menahan perintah battle (dulu field ber-HP rendah memicu "kabur" palsu ke layar kosong); dan tangga macet tidak lagi me-reset penghitungnya sendiri, jadi Tukar lalu Kabur benar-benar dijalankan. Giliran sungguhan juga harus punya **bingkai emas bar perintah** (terukur 130-253 px saat giliran, 0 di 20 frame field): lantai pucat map Mushroom dulu terbaca "label 49-110 px" sehingga bot menekan V-Breath ke field kosong 86 kali dalam 95 detik. |
| `v2.14` | Berhenti **membuang waktu di lantai pucat**: layar MENANG! dikenali dari judul putihnya, dan lantai/pavement map Mushroom ikut melewati ambang itu, jadi bot menekan Z berulang di field. Di `farm-105820.log` ada **261 `panel_advance`, 149 di antaranya `MENANG`**, dan **96 dari 96 `MENANG` itu masih punya HP terbaca** (panel hasil asli menutupi HUD partai, jadi HP selalu `-1`; semua `MENANG` asli di log ini memang `hp=-1`). Jalur cepat Z sekarang **hanya dipakai kalau bar HP tidak terbaca** (`$hp -lt 0`), sehingga tekan-Z palsu di field hilang tanpa mengubah jalur battle. Battle dari cast mancing tetap memakai jalur yang sama. |
| `v2.15` | **Heal benar-benar menyembuhkan.** Bot membuka tas, memilih Power Charge, daftar partner muncul, lalu tas ditutup tanpa HP naik; di `farm-114225.log` ada **8 `heal_fail` "target dialog did not open (dia=111)"** dan **0 heal berhasil** selama 9 menit, HP turun sampai 5%. Penyebabnya gerbang `DialogWhite`: kotak ukur tetap 110x27 px (ref 515..625 / 355..382) yang hanya **mengenai tepi atas** kotak "PAKAI KE SIAPA?", jadi dialog asli terbaca **111 px** di klien 955x693 (tanpa dialog malah 33 px) dan tidak pernah mencapai ambang **250** -> tombol "pakai" tidak pernah ditekan. Terukur di klien: satu Z memunculkan daftar (V-mon 329/5125), **Z berikutnya memakai itemnya** (V-mon 1329/5125, "T encher 5 -> 4"), dan dialog baru hilang setelah tas ditutup. Gerbang piksel itu dibuang; sekarang bot menekan Z, menutup tas, membaca HP, dan hanya mengulang sekali dengan **Enter** (hint game: `2/Enter pakai`) kalau HP belum naik. `CloseBag` juga memutar **Esc**, tombol yang ditawarkan tas sendiri (`Esc kembali` / `Esc tutup`). Bukti run live sesudah perbaikan: **heal 25% -> 44%, 44% -> 63%, 33% -> 52%**, `heals=3 heal_failed=0`. |
| `v2.16` | **Berhenti men-devolve digimon dan berhenti menyerah pada skill.** Dua keluhan: (1) DS penuh tapi seluruh battle hanya basic attack, (2) saat bisu bot menekan "Tukar" dan digimon justru **devolve**, sesudah itu hanya basic. Penyebab (2): rung `$frozen -ge 40` menekan X, empat Right, Z (= slot 5 "Tukar"); di klien asli itu men-devolve partner aktif, moveset-nya menyusut dan skill hilang. Rung itu dibuang; 40 s beku sekarang langsung **Kabur**. Penyebab (1) dua lapis: satu bacaan DS 750 ms sesudah tekan skill sudah dianggap gagal padahal biayanya belum terpotong (log `farm-122717.log`: `VBreath ... ds2=85` dua kali, lalu `skill_shift`, lalu **8 basic di ds=85**), dan probe ulang baru setelah 8 basic (~24 s). Sekarang ada bacaan DS kedua 950 ms sesudah bacaan pertama, probe ulang setelah **3** basic dengan jeda berlipat sampai 24 (moveset hasil devolve permanen, bisu tidak) dan kembali ke 3 setiap satu skill benar-benar menyala, lantai DS **5 %** (bukan 17 %/7 % yang persis sama dengan biaya V-Breath/Hammer Punch; di klien, "Shining V Force 199 DS" terhadap pool 1600 hanya 12 % jadi ditolak lantai 17 %), dan biaya per slot dipelajari dari cast pertama yang berhasil. Battle dari mancing lewat blok `--- battle turn ---` yang sama. Bukti sandbox: normal `VBreath×6 2/HammerPunch 1/basic×6` `ds_left=8 (2%)` `stall=0 shift=0`; `-Grey3` `shift=1` lalu HammerPunch×9 tanpa stall; `-GreySkill` (moveset devolve) `shift=3` tanpa macet; `-Silent` `refused=3 D2=3 shift=2` tanpa devolve; `-Fish` memakai skill yang sama; `-Field` `W=12 Z=0`. |
| `v2.17` | **v2.16 ditarik; bot kembali jalan.** Mesin dikembalikan **persis ke v2.15** (patch skill/probe/devolve v2.16 dibuang seluruhnya) plus dua perbaikan yang terbukti dari log Anda `farm-142116.log`. Keduanya kode lama, bukan v2.16. (1) Gerbang "wide plate" (dari v2.11) menyebut setiap label lebih lebar dari 130 ref-px sebagai panel hasil lalu menekan Z dan menyatakan "bukan battle", jadi pada giliran hidup yang labelnya memuat nama skill panjang — terukur **163 px** di klien 955x693, `Shining V Force 199 DS` — bot berputar `battle_start -> panel_advance -> battle_start` **19 kali, 0 serangan**, dengan `hp=51%` terbaca di setiap frame dan jam beku tak pernah jalan karena tiap putaran menghapus `$inBattle`. Panel hasil asli selalu ber-HP tak terbaca (`hp=-1`, terukur sejak v2.14), jadi gerbangnya sekarang menuntut syarat kedua itu. (2) Gerbang chat (v2.13) menyala di `40*sx^2` = **21 px** di klien ini, sedangkan kotak chat yang **tidak** fokus sudah mengukur **28 px** (caption + `Ketik pesan...`), jadi setiap putaran mengirim **Esc** — dan Esc di klien ini membuka **MENU**, sehingga bot menghabiskan satu menit membuka menu game di atas battle hidup (13x `bright=28`, `unknown_screens=48`, 0 serangan). Ambangnya **60*sx^2`: entri fokus kosong 34-39 px, teks yang diketik 304 px.** Bukti run live sesudah perbaikan: `14:31:57 BATTLE start hp=51% ds=85% plate=163` lalu `VBreath slot=3` + `HammerPunch slot=2` (bukan lagi `panel_advance`), `chat_lock=0`, `unknown_screens=0`. Sandbox: normal `VBreath x5 2/HammerPunch x2 1/basic x4` `stall=0 shift=0`; `-Fish` sama; `-Silent` `refused=3 confirm=9 shift=2`; `-Field` `W=8 Z=0 turns=0`. |
| `v2.18` | **Tiga permintaan battle v2.16 dikembalikan, kali ini tanpa freeze.** Freeze v2.16 ternyata bukan patch battle-nya — itu gerbang `wide plate` dari v2.11 yang sudah dibetulkan di v2.17, jadi v2.18 = v2.17 + patch battle. (1) *Cuma basic walau DS penuh*: skill dinyatakan mati dari **satu** bacaan DS 750 ms sesudah tekan, sebelum biaya tergambar; dua bacaan begitu menjatuhkan tangga ke basic selama sisa battle. Sekarang ada **bacaan kedua ~1 s kemudian**, lantai DS **5 %** (bukan biaya V-Breath 17 %, yang membuat "Shining V Force 199 DS" pada pool 1600 = **12 %** ditolak walau DS penuh), probe ulang slot teratas **setelah 3 basic** dengan jeda berlipat sampai 24 kalau probe kosong, dan biaya per slot dipelajari dari cast pertama yang benar-benar memotong DS. Bukti live: `14:52:14 BATTLE start hp=56% ds=97%` lalu `VBreath slot=3 -> ds2=85` (12 %, di bawah lantai lama) — `skill_fired=1`. (2) *Tukar men-devolve*: rung beku 40 s mengirim X, empat Right, Z, konfirmasi; di klien asli itu tidak menukar partner tapi **men-devolve** digimon aktif, dan moveset yang menyusut itulah sebab semua giliran berikutnya jadi basic. Rung dibuang: 40 s beku langsung **Kabur** (`stuck_tukar` = 0, terbukti `14:51:45 STUCK 40s frozen -> Kabur`). (3) Battle dari mancing memakai blok `--- battle turn ---` yang sama, jadi kedua perbaikan berlaku di sana (`-Fish`: `VBreath x6` sama seperti farm). Sandbox: normal `VBreath x6 2/HammerPunch 1/basic x3` `stall=0 shift=0`; `-Fish` sama; `-Silent` `refused=3`; `-Grey3` turun ke `HammerPunch` tanpa macet. |
| `v2.19` | **Tangga macet tidak pernah habis lagi; tidak ada lagi ribuan basic ke layar yang menolak tombol.** Log `farm-152029.log` (5002 baris) berisi **3820 `basic`** antara `17:15` dan `18:31` dengan **`hp=29 ds=4` tidak pernah berubah** dan tangkapan layar Anda menunjukkan kursor berhenti di **`Tukar`**: setiap **X** membatalkan daftar tukar yang baru dibuka **Z** sebelumnya, jadi tidak ada satu giliran pun yang selesai dan **76 menit** run itu hangus. Penyebabnya: tangga beku v2.18 berhenti di rung **80 detik** (`stuckStage -lt 4`), lalu setiap putaran berikutnya **jatuh ke tangga serangan** dan menekan X+Z ke layar yang sama. Sekarang rung dihitung dari detik beku (`$frozen / 20`, tanpa batas) dan setiap rung **di atas 80 detik menekan tombol yang belum dipakai rung sebelumnya**: **Left** menarik kursor yang berhenti di daftar perintah kembali ke slot 1, **Enter** dan **2** menjawab hint `Panah pilih 2/Enter konfirmasi`, **Right** memajukannya. Lewat rung Kabur (40 s) tangga serangan **dilewati total**, jadi tidak ada lagi basic yang dibuang; setiap **180 detik** frame dibuang dan disegarkan ulang persis seperti start baru (pemulihan yang di klien asli langsung membebaskan layar beku ini). Rung lama tidak diubah: **20 s** lepas tombol hantu + Enter + 2, **40 s** Kabur (tanpa Tukar), **80 s** siklus panel. Bukti sandbox `-GreyAll` (frame yang menelan semua tombol): **45 basic dalam 130 detik** sebelum perbaikan, sesudahnya **9 basic** yang semuanya sebelum rung 40 detik dan **0 sesudahnya**, dengan urutan log `stuck_flush -> stuck_kabur -> stuck_panel -> stuck_cycle -> stuck_reset`. Regresi tidak berubah: normal `VBreath x6 2/HammerPunch 1/basic x9` `skill_fired=7`, `-Silent` `refused=4`, `-Grey3` `HammerPunch x11`, `-Fish` sama dengan farm. |
| `v2.20` | **Battle tanpa label tidak lagi dianggap lapangan: bot tidak jalan di tempat 7 menit.** Run live `farm-190320` diam dari `19:17:07` sampai `19:24:11` - **tujuh menit, nol baris log** - berdiri di layar battle yang sudah selesai. Frame itu terbaca `map=955..1007` (header map menembus HUD battle), **`plate=0`**, `gold=134`, `hp=90 ds=5`; aturan lama "header map = lapangan" membuat bot menyimpulkan lapangan lalu menekan **W/A/S/D** ke layar battle, jadi gilirannya tidak pernah selesai. Kerangka emas bar perintah **plus** HUD party hanya ada di battle (emas terukur **0 di setiap frame lapangan**, HUD party hanya muncul saat battle), jadi pasangan itu sekarang dihitung sebagai giliran walaupun label aksinya tidak terbaca. Jalur panel juga tidak lagi berputar tanpa ujung: bot mengayun **X/Z/X/I** tanpa tangga sendiri, dan di run ini naik sampai **`Z step 382`** (246 baris `panel_advance`, `hp=11 ds=5` tidak berubah dari `19:26` sampai `19:35`) di layar yang hint-nya bertulis **`Panah pilih 2/Enter konfirmasi`**. Sekarang layar pertarungan yang `hp|ds`-nya tidak berubah **20 detik** diserahkan ke tangga tak terbatas yang sama, dan tangga konfirmasi berhenti memanjat di 20 detik supaya rung **Left/Enter/2/Right**, siklus **Esc**, dan penyegaran **180 detik** yang jalan. Satu **X** lalu **Z** manual membebaskan layar ini, dan itulah yang kini dilakukan bot sendiri. Bukti sandbox `-NoPlate` (battle dengan kerangka emas + HUD tapi label 0 px): sebelum perbaikan **82 langkah field, 0 tombol, 0 giliran**; sesudahnya **0 langkah field**, `VBreath x6` + `HammerPunch`, `unknown_screens=0` - identik dengan giliran normal. Regresi tidak berubah: `-Field` tetap `field_walks=71` tanpa serangan, `-Silent refused=5`, `-Grey3 HammerPunch x12`, `-WidePlate` dan `-Fish` sama. |
| `v2.21` | **Bot berhenti menyerang peta kosong: kerangka bar perintah diukur sebagai satu garis emas, bukan sebagai cahaya di seluruh band.** v2.20 menganggap "kerangka emas + HUD party = battle", dan anggapan itu salah di GuSlinger 1F: lantainya pucat sehingga band probe terbaca `bar=3020`, dan cincin lantai yang menyala terbaca `gold=90/72`, padahal tidak ada bar perintah sama sekali. Bot lalu bertarung dengan peta kosong - run `farm-195425` mencatat **33+ baris `basic`** dengan `hp=97 ds=67` tidak berubah. Sekarang yang dihitung hanya **garis emas terpanjang pada satu baris band** (`BarGoldLine`): **112 px** (`live-now`), **196 px** (`live-216-now`), **172 px** (`dw3-live2`) di frame battle macet, sementara **tidak ada satu baris pun** di frame lapangan yang melewati **12 px** (`live5` = 12 px, `field1616` = 0). Bukti sandbox `-PaleField` (lantai pucat + cincin emas + HUD terbaca, tanpa bar perintah): v2.20 menghabiskan **15 giliran palsu, 8 `basic`, 7 serangan palsu**; v2.21 mencatat **0 serangan, 0 baris log, `field_walks=76`** - bot berjalan di lapangan seperti seharusnya. Regresi tidak berubah: `-Field field_walks=66`, `-NoPlate` 0 langkah field + `skill_fired=7`, normal `skill_fired=7`, `-Grey3 skill_fired=11`, `-Silent refused=4 chat_lock=1`, `-WidePlate`/`-Fish` sama, `unknown_screens=0` di semua kasus. |
| `v2.22` | **DS akhirnya terbaca: bot berhenti membakar giliran untuk skill yang tidak bisa dipakai.** `HpDs` mengambil dua frame emas pertama di kolom kiri dan menyebutnya HP lalu DS. Saat DS hampir habis, barnya hanya menggambar **1 px** isi, aturan lama menuntut **2 px**, jadi bar **EXP** di bawahnya yang dilaporkan sebagai DS. Live pukul **21:00** layar menampilkan `HP 5108/5418`, `DS 4/525`, `EXP ~69%` sementara engine membaca **`hpds=91/69`**; karena `$ds -ge $need` selalu benar, bot menghabiskan giliran mencoba cast tanpa DS (baris `skill_shift`, lalu `basic`). Sekarang bar EXP dikenali dari isinya yang **oranye** (`R>=200` dan `B<=80`) dan DS kosong boleh **1 px**: frame yang sama terbaca **`91/1`**, battle live pukul **21:02** (`HP 25784/27349`, `DS 9/1295`) terbaca **`92/1`**. |
| `v2.23` | **Panel MENU tidak lagi mengunci bot: Esc buta diganti deteksi panel.** Bot menembak **Esc setiap 3-4 detik** di GuSlinger 1F (log `00:23:13` .. `00:23:43`, baris `CHAT entry was focused (bright=71)`), dan Esc di klien ini justru **membuka panel MENU** (`Lanjutkan / Pengaturan / Kembali ke layar judul / Tutup game`), jadi bot berputar di panel itu dan tidak pernah bertarung. Sebabnya probe chat v2.13 membaca kotak **kanan bawah** (`x=0.78W..0.985W`), sementara jendela chat sudah dipindah ke **kiri bawah** — probe itu kini mengukur lantai GuSlinger dan membaca `bright=71`. Kecerahan tidak bisa dipakai lagi, jadi Esc hanya dikirim kalau **tidak ada apa pun yang berubah selama 6 detik** (`$turnAt` di-reset di setiap frame lapangan; dulu jam beku ikut naik selama berjalan karena HP/DS hanya bergerak di battle). Panel MENU punya detektornya sendiri: baris pilihan yang disorot adalah **satu garis coklat datar 254 px pada 7 baris berturut-turut**, sedangkan run coklat terpanjang di lapangan **39 px**, di battle **0 px**, di tas **2 px**. Bukti sandbox mode baru `-Menu`: `menu_close=1`, `Esc/menu` sekali, lalu **13 giliran** (6 VBreath + HammerPunch + 6 basic) — identik dengan run normal; `-Menu -Field` juga `menu_close=1` lalu `field_walks=11`. Regresi: `-Field`/`-PaleField` `menu_close=0` dengan **0 serangan**, `-NoPlate`/`-Grey3` menyerang seperti biasa, `-ChatTrap` tetap pulih (`chat_lock=1`). Live v2.23 (150 s): 4 `battle_start`, 8 `VBreath`, 2 `HammerPunch`, **0 basic**, **1 `menu_close`** (Esc manual → `run=254` → ditutup satu putaran), **0 `chat_lock`**, 0 `stuck_cycle`, `unknown_screens=1`. |
| `v2.24` | **Giliran battle benar-benar tereksekusi, dan peta kosong tidak lagi diserang.** (1) Konfirmasi serangan ternyata **Enter**, bukan Z: hint bar perintah berbunyi `Panah pilih 2/Enter konfirmasi`. Live di peta luar angkasa level 55, Z membiarkan `Serang` terbuka dengan musuh tetap **5600/5600** selama satu menit (log `06:28`-`06:29` memposting VBreath/HammerPunch/basic tiap 3 detik, HP musuh tidak bergerak), angka `2` pukul `06:30:10` juga tidak mengubah apa pun, dan **Enter** pukul `06:30:45` memainkan `V-mon menyerang!` dengan **569 damage**, target turun ke **5931**. Sekarang giliran dikirim dengan Enter. (2) Label aksi diukur dari **piksel glyph tan**-nya, bukan dari bentangnya: di GuSlinger 1F lantai pucat membuat bentang terbaca **75 px**, jadi v2.23 menghabiskan **25 menit** menyerang peta kosong (`farm-054236`: **483 baris `basic`**, HP `88 -> 97`, DS `1`, MENU dibuka tiap 3 detik). `TanLabel` menghitung glyph tan (`R>=190`, `G>=150`, `B<=160`) di band yang sama: lapangan **11..36 px**, bar perintah asli **1016..1717 px**, submenu item **315 px**; ambangnya `300*sx^2`. (3) Kalau **120 detik** tidak ada battle, log menulis baris `no_battle` supaya jelas karakter diparkir di zona aman, bukan bot hang. Bukti sandbox: `NORMAL` **11 giliran** (6 VBreath + HammerPunch + 4 basic), `-Field` **0 giliran**, `-PaleField` **0 giliran**, `-NoPlate` **11 giliran**. Live v2.24 di GuSlinger 1F (180 s): **6 `battle_start`**, **7 VBreath**, **2 basic**, **1 `heal`** (hp 48 -> 61), **8 `MENANG`**, **0 `stuck_cycle`**, **0 `menu_close`**, **0 `chat_lock`**, **0 baris `basic` di lapangan**. |
| `v2.25` | **Bar HP akhirnya terbaca: bot berhenti menyerang di HP 24% dan Power Charge benar-benar diminum.** Uji "oranye" v2.22 (`R>=200` dan `B<=80`) dipakai untuk membuang bar EXP, tapi isi bar **HP** ternyata kuning **`255,216,74`** dan ikut lolos uji itu, sementara isi EXP `255,156,28`. Akibatnya frame HP dibuang dan frame **DS** yang dicatat sebagai HP: pada klien **919x740** layar menampilkan `HP 1401/5816` (24%) dan `DS 364/829`, engine membaca **`hp=66 ds=-1`**. Bot karena itu menyerang di HP 24% dan tidak pernah minum Power Charge (ambang heal `55`, ambang kabur `30` tidak pernah tercapai karena HP palsu selalu 66-67). Sekarang uji oranye juga menuntut **`G<=190`** (G memisahkan HP dan EXP sejauh **60 px**), frame yang sama terbaca **`23/66`**, dan di live run berikutnya heal langsung bekerja: `08:11:26 heal 23 -> 41`, `08:11:57 heal 41 -> 59`, lalu field `HP 5636/5816` (97%). Tiga pengaman ikut masuk di versi ini: (1) frame yang HUD-nya tiba-tiba mengecil (`cb` 731 -> 563 saat fade) tidak lagi dianggap panel - dulu frame itu terbaca `hp=-1 map=0 chat=114` dan dibalas Z di lapangan; (2) `chat_lock` butuh **dua frame** cerah berturut-turut (dulu satu frame banner battle `241` sudah cukup untuk Esc, dan Esc di klien ini membuka MENU) dan dilarang saat panel MENANG/MENU terbaca; (3) HP rendah butuh **dua bacaan** sebelum Kabur, dan selama menunggu konfirmasi bot **tidak menyerang** - dulu satu frame hit flash `hp=12` (party asli 82%) langsung memicu Kabur, dan HP 23% sempat dipakai menyerang dulu. Sandbox: `NORMAL` 7-10 giliran (VBreath + HammerPunch + basic, Enter saja, `Z=0`), `-Field`/`-PaleField` 0 giliran, `-Silent refused=3` lalu turun skill, `-ChatTrap` pulih sekali Esc, `-Menu menu_close=1`, `-NoPlate`/`-WidePlate` menyerang normal. |
| `v2.26` | **Enter dihapus dari semua aksi: konfirmasi giliran sekarang Z.** Klien terbaru menulis hint `Z/Enter`, dan v2.24 mengirim **Enter**. Di klien ini Enter membuka **kotak free chat**; kotak itu memegang fokus keyboard, lalu semua tombol bot masuk ke dalamnya dan giliran menggantung (pola yang sama dengan bug v2.13). Sekarang **tidak ada satu pun `0x0D`** yang dikirim ke game: konfirmasi serangan, dialog status/bisu, tombol "pakai" item, dan siklus tangga macet semuanya memakai **Z (VK `0x5A`, scan `0x2C`)**, dengan digit `2` sebagai rung kedua di tangga konfirmasi. Aturan ini ditulis di `AGENTS.md` dan dijaga `scripts/check-keys.ps1`; `build-gui.cmd` membatalkan build kalau `0x0D` muncul lagi di kode. |
| `v2.27` | **Lapangan bergaris emas tidak lagi diserang, dan battle tidak lagi ditinggal di detik ke-40.** Pagar emas Shell Beach masuk ke band command bar dan terbaca satu run **71..204 px**, jadi bot mengira sedang battle lalu menekan `basic` berulang tanpa musuh: tidak pernah ada `MENANG`, `hp=97 ds=1` beku, dan karakter diam (`farm-101323`, live 10:47). Kerangka emas sekarang wajib disertai **plakat gelap** di bawahnya (`BarPlaque`; bar asli **29-40 %**, lapangan **10-15 %**, ambang **22**), jadi lapangan kembali dilewati walker dan `battle_start` hanya muncul di battle asli. Jam beku juga tidak lagi hanya memantau HP/DS: **basic attack tidak mengubah keduanya**, jadi battle sehat terbaca beku (live 10:41: `33 basic` di `hp=97 ds=1`, `Kabur` di detik ke-40, tidak pernah `MENANG`). Sekarang **isi bar HP musuh** ikut dihitung (`EnemyHp`; live **1548 -> 1032 -> 516 -> 0** saat tiap musuh mati), jadi setiap pukulan yang mendarat mereset jam beku. Konfirmasi giliran tetap **Z** (diuji live: `2` tidak menutup perintah "Run", Z berikutnya mengakhiri battle); Enter tetap dilarang. Uji hint row dihapus dari `$turnReady` (dialog bisu sudah ditangkap `inBattle` + plate `1..3`) dan panel MENANG mereset `$inBattle`. |
| `v2.28` | **Tebing Shell Beach tidak lagi dipalsukan jadi battle.** v2.27 menuntut kerangka emas + plakat gelap, dan itu masih lolos di lapangan: run GUI live `farm-133155` pukul 13:32 berdiri dekat tebing dan mencatat **30 `basic`** dengan `e=14`, `gold=115`, `plaque>=22` - tebing di belakang pagar membuat band probe gelap, jadi plakat palsu. Giliran sekarang juga wajib membawa **HUD musuh** (`EnemyHud`: baris yang memuat run panel maroon `42,8,16` sepanjang **70+ px** di daftar kanan atas; terukur di **1121x691**, live 12 Des 2026: lapangan **0-1 baris**, `after_panel` **1**, battle asli **5-69 baris**). Warna panel tidak berubah saat HP turun, jadi detektor ini tetap benar walau isi bar sudah kuning dan `EnemyHp` meleset. Uji ulang live sesudah gerbang ini: `battle_start` + landing basic `e=1039 -> 523`, `MENANG` 8x, `0 stuck`, **0 basic di lapangan** (`dw3-live227g.log`, verdict LULUS). Konfirmasi giliran tetap Z, Enter tetap dilarang. |
| `v2.29` | **Tas tidak lagi disangka panel MENU: bot berhenti memutar Esc/Z di dialog "USE ON WHOM?".** Log `farm-183137` memperlihatkan bot terjebak **257 detik** di layar tas (18:43:32..18:47:49) lalu mengulang pola yang sama mulai 18:49:28 sampai dihentikan: **366 baris**, `menu_close run=320 try=1 -> Esc` dan `panel_advance MENANG win=245` bergantian tiap detik, HP/DS tak pernah terbaca, tidak ada `heal` maupun `MENANG`. Baris pilihan item di tas adalah **garis coklat datar yang sama** dengan baris sorot panel MENU (keduanya `run=320`), dan banner **"USE ON WHOM?"** berisi teks putih di kotak `WinTitle` (`win=245`, di bawah 534 milik panel hasil), jadi satu frame terbaca MENU dan frame berikutnya terbaca panel MENANG. Esc ("back") lalu Z ("use") bergiliran tanpa pernah menutup tas. Sekarang `InvPct >= 15` (satu-satunya sinyal yang tidak bisa dipalsukan panel ESC karena mengisi grid item) mengirim frame tas ke `CloseBag` - **Esc, X, I** - sebelum aturan MENU jalan; **X** adalah tombol yang tidak pernah dikirim siklus lama, dan X-lah yang membatalkan "USE ON WHOM?" sehingga I berikutnya menutup tas. Dua pengaman ikut masuk: (1) jalur cepat panel MENANG kini menuntut `invPct < 15`, jadi Z tidak lagi dipakai membuang item di tas; (2) penghitung `$menuTries` tidak lagi direset oleh **satu** frame bersih - frame bergantian dulu membuat `try` selalu 1 sehingga rung Z di detik ke-6 **tidak pernah** ditembak; sekarang reset butuh **8 frame bersih** berturut-turut. |
| `v2.30` | **Battle di medan bersalju akhirnya dikenali: bot berhenti berdiri 5 menit di giliran hidup.** Run live `farm-082106` di Snow Mountain berhenti di layar battle yang menunggu tombol: command bar-nya **biru dengan baris `Run`**, bukan bingkai emas (`gold=24`, `line=2`, `goldOk=false`, `plaque=21`), padahal **HUD musuh 41-46 baris** dan hint-nya `Arrows choose 2/Enter confirm`. v2.28/v2.29 hanya percaya kerangka emas, jadi seluruh giliran tidak dianggap battle: **5 menit `panel_advance` Z/X/I**, satu `heal_fail` "inventory did not open", dan `no_battle` 241 detik. Sekarang giliran punya satu jalur bukti tambahan: **baris hint** di band yang sama (`hint` 216-313 px di giliran asli) **hanya kalau HUD musuh >= 20 baris**. Gerbang 20 baris itu wajib: draf pertama tanpa gerbang itu menyerang peta Snow Mountain selama 3 menit (`battle_start` berulang `e=4`, DS tidak pernah turun) karena frame lapangan juga mengukur hint 121-645 px dengan HUD musuh 0-5 baris. Bukti live 13 Des 08:44-08:51 (`farm-084447.log`, GUI v2.30): **5 battle, 4 V-Breath benar-benar memotong DS 97 -> 73 -> 51 -> 27, 5 `MENANG`, 1 heal 44% -> 97%, 0 `heal_fail`, 0 `no_battle`**, dan **0 frame lapangan yang dianggap giliran** (`probe_now`, `field_now3`, `after_panel`, `live_stopped`, `soak_a`, `pair_a`, `cap_084143` semuanya `TURN=false`; frame battle `now_a`, `probe_live2`, `state_final`, `turn_before`, `engine_battle1` `TURN=true`). |
| `v2.31` | **Flee yang gagal tidak lagi final, dan `MENANG` akhirnya dikenali di GuSlinger/Central Park.** Tiga cacat live 13 Des: (1) 10:06:00 layar menampilkan **"Seraphimon gagal kabur!"** pada `hp=13`; `$fledThisBattle` dulu menahan semua percobaan berikutnya, jadi bot menyerang di `hp=2` sampai digimon mati (`10:06:09 hp 2 -> 97` = swap, **Bearmon 0/4212** di panel MENANG). Sekarang flag di-arm ulang tiap turn selama HP masih < 30% (cooldown 3 detik, maks 4 percobaan) dan log menulis `try=N`. (2) Giliran dengan skill tersangkut di **target-mode** (`Battle Tomahawk 71 DS`, DS 0%, status Bisu) lolos dari semua rung: `10:18:51..10:21:40` mencatat **43 `basic`** dengan `hp=18 ds=1 e=0`, lalu `stuck_flush`/`stuck_kabur`/`stuck_panel`/`stuck_cycle` semua gagal. `X` hanya membatalkan prompt target dan `Z` membukanya lagi. Rung 60 detik sekarang menekan **Left + Z**; diuji manual pada frame itu: satu `Left` memindahkan cursor ke **"Serang"** dan `Z` langsung mendaratkan **3605 damage**. (3) `MENANG` **0 baris** di GuSlinger/Central Park: panel hasil terukur `win=433`, `invPct=44`, sedangkan tas `win=213`, `invPct=41` - gerbang v2.29 `invPct < 15` justru memblokir panel dan tidak memisahkan tas. Ambang sekarang `win >= 450*sx^2` (323 px di 1103; Snow Mountain 524, GuSlinger 433, tas 213). Heal juga membaca HP sekali lagi sebelum membuka tas supaya potion tidak terbuang di frame transisi (`heal_noop 41->41` Central Park 09:44:54). Bukti live v2.31 (`farm-102645` + `farm-103030`, 10:26:45-10:37:34): **8 `battle_start`, 13 `MENANG` (`win` 408..2205), 6 heal (`17->36, 36->54, 25->44, 39->57, 52->70, 34->53, 53->71`), 0 `heal_noop`, 1 `flee try=1`, 0 `stuck_*`, 0 `no_battle`**; fixture Snow Mountain 5/5 `TURN=true`, GuSlinger `gs_final` `TURN=true`, semua frame lapangan `TURN=false` (termasuk `gs_state2` dengan `plate=50`). Uji live Central Park 13:28-13:56 (`farm-132816`, GUI v2.31): **25 `battle_start`, 62 `MENANG`, 9/9 `VBreath` benar-benar memotong DS, 35 `basic` setelah DS 1%, 1 heal `52->70`, 0 `heal_noop`, 0 `stuck`, 0 `flee`**, HP terendah 52%. Command bar **teal/hijau** (`goldOk=false`, `hint=335`, `hudRows=26`) tetap diterima sebagai giliran; dari **45 frame hub** (banyak pemain) hanya 2 yang `TURN=True` dan keduanya battle asli. |
| `v2.33` | **Heal Central Park ternyata tidak pernah memakai item sama sekali, dan panel MENANG satu party terlewat 3 px.** Soak `farm-163840` (16:38:43-16:54:04, Patamon Lv 51 + Bearmon + Azumon) mencatat **4 `heal_noop`** (`27->27`, `23->23`, `19->19`, `19->19`), party turun ke 19%, **20 `flee`**, 0 serangan - dan **tas tidak kehilangan satu item pun** (region slot 1 identik byte-per-byte, `0` dari `5500` piksel berubah). Sebabnya urutan tombol: `I` membuka tas, `Z` pertama hanya **mengangkat** item dan memunculkan dialog **`PAKAI KE SIAPA?`** berisi Patamon / Bearmon / Azumon, lalu **`Z` kedua** baru memakai item ke baris yang tersorot (paling rendah HP). v2.33 berhenti sesudah satu `Z` dan menutup tas, jadi item tidak pernah masuk. Uji manual di dialog yang sama: satu `Z` = `782 -> 1782` HP, tepat heal 1000. Sekarang `Z` kedua dikirim hanya kalau dialog benar-benar tampil, karena dialog **tetap terbuka** sesudah item terpakai dan `Z` tanpa gerbang = double spend lama. Detektornya `HealDialog`: memindai band `0.375..0.480 W` x `0.38..0.48 H` dan mengambil baris terpadat - dialog terbuka **116-118** px putih, tas biasa **20**, lapangan **8**, frame battle **15-37**; koordinat ref absolut tidak dipakai karena dialog itu duduk **21 ref-px lebih rendah** di tangkapan bot (1119x763) daripada di screenshot 1103x724, dan kotak absolut lama membaca `110` sehingga gerbangnya sendiri yang memblokir heal. Cacat kedua: panel MENANG party ini terukur **`win=432`**, sedangkan gerbang v2.31/v2.32 menuntut **435** (`450*sx^2`), jadi panel hasil terlewat 3 px dan bot masuk siklus `Z` lambat; ambang sekarang **`380*sx^2` = 368** (44 px di atas tas terlebar 324, 64 px di bawah panel tersempit 432). Sisa isi v2.33: heal hanya dibuka kalau **dua capture segar 400 ms** sama-sama di bawah `$HealBelow` (satu frame pernah membaca `41` pada bar 93%), **satu item per heal** tanpa retry, verifikasi pasca-minum **6 bacaan x 700 ms**, `heal_noop` hanya **menjeda heal 5 menit** (`$healOffUntil`) bukan mematikan untuk sisa run, `swap` dan kabur sama-sama menuntut **>=2 bacaan rendah** di ring 6 frame. Bukti live: `farm-170155` (17:01:57-17:15:37) **16 `battle_start`, 44 `MENANG` (`win=536`), 9/9 `VBreath` memotong DS, 1 `HammerPunch`, 19 `basic`, HP terendah 40%, 0 `flee`, 0 `swap`, 0 `stuck_*`, 0 `no_battle`**; `farm-171942` (17:19:44-17:33:30) **10 `battle_start`, 27 `MENANG`, 5/5 `heal` (`36->60`, `44->65`, `48->72`, `52->78`, `36->60`), 0 `heal_nodlg`, 0 `heal_noop`, 0 `heal_fail`, 0 `flee`, 0 `swap`, 0 `stuck_*`, HP terendah 36%** dengan tas **29 -> 24** = tepat **satu** item per heal. VBreath 0 di run kedua bukan regresi: DS party itu 2% sepanjang soak, jadi tangga turun ke basic (21 baris, tidak menumpuk). **Bukti v2.33 di dua map lain (GUI v2.33, sesudah rilis):** Snow Mountain `farm-175633` (17:56:39-18:10:49) **18 `battle_start`, 36 `MENANG`, 7/7 `VBreath` memotong DS (DS pulih dari 0%), 2 `HammerPunch`, 25 `basic`, 3/3 `heal` (`47->72`, `53->78`, `45->70`) dengan tas 24 -> 21, HP terendah 45%, 0 `heal_noop`/`flee`/`swap`/`stuck`/`no_battle`, 2 `heal_fail` "inventory did not open" yang tidak membuang item dan pulih pada percobaan berikutnya**; GuSlinger 1F `farm-182129` (18:22:08-18:35:29) **18 `battle_start`, 49 `MENANG` (`win=536`/`2116`), 12/12 `VBreath`, 2 `HammerPunch`, 31 `basic`, 4/4 `heal` dengan tas 123 -> 119, HP terendah 45%, 0 `heal_fail`/`heal_nodlg`/`heal_noop`/`flee`/`swap`/`stuck`/`no_battle`**. Verdict v2.33: **GuSlinger 9.8, Central Park 9.7, Snow Mountain 9.6** (dua buka tas gagal). Catatan angka tas: nilai di tas bisa **cache basi** - pernah tampil `90` padahal server `29`, dan `21` padahal server `123` - jadi akuntansi item hanya sah kalau frame sebelum/sesudah diambil dengan cara yang sama dan dicocokkan dengan jumlah baris `heal`. |
| `v2.34` | **Daftar `PAKAI KE SIAPA?` disembuhkan seluruhnya, bukan hanya baris teratas.** Sebelumnya satu event heal hanya menekan Z sekali dan item jatuh ke satu digimon. Sekarang bot membaca kolom angka hijau `cur/max` tiap baris daftar tanpa OCR (glyph kiri dibandingkan piksel-per-piksel dengan glyph kanan di sekitar slash; sama = HP penuh), menekan Z berulang pada baris yang belum penuh (satu item = 1000 HP) sampai penuh, turun dengan `Down` ke baris berikutnya, dan mengulang sampai semua digimon di daftar penuh. Hash piksel baris mendeteksi Z yang tidak berefek (stok habis) supaya potion tidak terbuang; log heal kini mencatat `rows= spent=`. |
| `v2.35` | **Baris HP kuning yang sedang disorot akhirnya terbaca, jadi digimon urutan satu benar-benar sembuh.** Live 11:30: `heal ... rows=0 spent=0 list=True` - baris teratas `PAKAI KE SIAPA?` yang disorot kursor mencetak angka `cur/max` dengan warna kuning `(255,216,74)`, bukan hijau `(110,230,154)` seperti baris lain, sehingga `HealState` melewatkannya. Mask sekarang menerima kedua warna. Heal juga dipicu begitu bar HP tidak hijau penuh (default `-HealBelow 100`, fill kuning/merah di-cap 99, fill hijau penuh dinormalkan 100), dan tiap 60 detik bot memeriksa daftar party lewat tas supaya slot 2/3 yang kuning ikut sembuh walau lead penuh. Sukses palsu `end>before` tanpa item terpakai tidak lagi dihitung heal. |
| `v2.36` | **Jalan auto-farm cukup bolak-balik A dan D di lokasi awal, tanpa W/S.** `$dirs` hanya `A, D` (0x41/0x1E, 0x44/0x20) dan tap bergantian A→D→A→D, jadi karakter tidak pergi meninggalkan titik parkir; encounter tetap terpicu. |
| `v2.37` | **Hotkey global F9 untuk mulai / hentikan bot.** GUI mendaftarkan `RegisterHotKey` F9, jadi F9 bekerja walau jendela GUI tidak fokus (misalnya saat game atau aplikasi lain aktif); `WM_HOTKEY` memanggil toggle yang sama dengan tombol dan Enter. Fallback `ProcessCmdKey` tetap menangani F9 saat GUI fokus. Petunjuk di GUI dan README diperbarui. |
| `v2.32` | **Party tidak lagi mati diam-diam di Snow Mountain.** Soak v2.31 14:02-14:26 (`farm-140202`) mencatat **2 digimon hilang tanpa jejak**: `14:21:14 heal 19 -> 97` sebenarnya **swap setelah mati** (bukan potion), dan `14:23:44 heal_noop 16 -> 16` membakar **dua Super Charge** (tas masih 110) untuk lead 16% yang tetap 16% lalu mati di `14:24:28` (`16 -> 97`). Kabur tidak pernah terpicu karena `$hpLowRuns -ge 2` menuntut bacaan kedua, dan dua giliran itu cukup untuk mati. Tiga perubahan: (1) **HP < 20% langsung Kabur pada bacaan pertama** (20-30% tetap butuh dua bacaan supaya bar berkedip tidak membuang giliran); (2) **`heal_noop` mematikan heal untuk sisa run** - item tidak dibuang lagi per lintasan lapangan, karena Kabur lebih murah dan tidak menyentuh tas; (3) kematian dicatat sebagai **`swap`** (jendela 6 bacaan HP keluar dari rentang rendah), bukan disamarkan jadi `heal`. Akar masalah kedua ikut ditutup: bar party klien ini **bergantian dua kotak tiap frame** (`24, 97, 24, 97` selama dua menit di 14:31), jadi `$turnKey` berubah tiap frame, **jam beku tidak pernah mencapai 20 detik**, dan tangga unstick tidak pernah jalan - run 14:29-14:42 berakhir **73 `basic` di ds=1 dengan `e=561` tidak bergerak** dan **0 baris `stuck_*`**. Sekarang kunci jam butuh **dua bacaan identik** sebelum reset ($keyCand/$keyCandRun). Bukti live v2.32 (`farm-144922`, 14:49:39-15:02:13, GUI v2.32): **21 `battle_start`, 37 `MENANG`, 12/12 `VBreath` memotong DS, 2 `HammerPunch`, 17 `basic`, HP terendah 43%, 0 `swap`, 0 `stuck_*`, 0 `heal_noop`, 0 `no_battle`**, dan **0 `basic` di ds=1** (wedge tidak berulang). |

Ambil versi tertentu dengan `git checkout v2.0`.
Versi yang sedang dinyatakan stabil: tag `stable` (sekarang **v2.37**: hotkey global F9 mulai / hentikan bot, heal semua baris HP, auto-farm bolak-balik A/D), `git checkout stable`.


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

![GUI saat bot jalan](docs/gui-running.png)

Isinya:

- **MULAI FARM / MULAI MANCING** — satu tombol besar; berubah jadi **HENTIKAN
  BOT** (merah) selama bot jalan, sama seperti menutup jendela bot
- **F9** — hotkey global mulai / hentikan bot, bekerja walau GUI tidak fokus
  (misalnya saat game aktif). **Enter** juga toggle saat GUI fokus
- **FARM / MANCING** — pilih mode sebelum start (segmented control)
- **TAP JALAN** — slider 40–400 ms, default 150
- **DURASI** — stepper menit, `∞` = tanpa batas
- **LOG AKTIVITAS** — keluaran bot (HP/DS, aksi, battle, heal) plus baris
  "masih berjalan" tiap 15 detik kalau bot sedang sepi
- **FOLDER LOG** — membuka `logs\` di Explorer
- Timer sesi, indikator `GAME TERHUBUNG`, dan jumlah aksi/encounter di kartu status

Catatan:

- GUI dan `dw3-farm.ps1` harus satu folder. Kalau `dw3-farm.ps1` ada di sebelah
  exe, file itu yang dipakai (jadi update skrip tidak perlu build ulang); kalau
  tidak ada, exe memakai salinan skrip yang ditanam di dalamnya.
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
| `dw3-farm-gui.exe` | GUI portable: Mulai Farm/Mancing, Stop, pengaturan tap, aktivitas bot |
| `dw3-farm.ico` | ikon jendela + taskbar (hexagon DW3), ikut ditanam ke exe |
| `dw3-farm.ps1` | mesin bot (mode farm & mode mancing) |
| `start-farm.cmd` | peluncur farm (klik dua kali = tanpa batas, `start-farm.cmd 120` = 120 menit) |
| `start-farm-fish.cmd` | peluncur farm + mancing (klik dua kali = tanpa batas) |
| `logs/farm-*.log` | catatan tiap aksi: waktu, hp, ds, panjang nama aksi, hp/ds sesudah aksi |
| `logs/fish-*.log` | catatan sama untuk mode mancing |
| `gui/Dw3FarmGui.cs` | sumber GUI (C# WinForms) |
| `build-gui.cmd` | kompilasi ulang `dw3-farm-gui.exe` |
| `docs/gui-*.png` | tangkapan layar GUI untuk README |
