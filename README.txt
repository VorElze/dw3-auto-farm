AUTO FARM DW3 ONLINE (latar belakang)
=====================================

APA INI
  Bot yang mengetuk pola jalan W-S-A-D pendek untuk memicu encounter, lalu
  menyelesaikan pertarungan memakai serangan biasa + 2 skill, dan minum
  Power Charge saat HP rendah. Berjalan tanpa mengambil fokus/cursor:
  Anda tetap bisa bekerja di aplikasi lain.

  Ini terpisah dari auto-battle VIP. Tombol O tidak dipakai sama sekali.

UNDUH
  github.com/VorElze/dw3-auto-farm/releases
  Setiap rilis punya dw3-farm-gui.exe (portable, satu file, klik dua kali)
  dan dw3-auto-farm-vX.Y.zip (paket lengkap + sumber). Versi lama tetap bisa
  diunduh, jadi update bermasalah bisa dikembalikan ke rilis sebelumnya.
  Versi yang dinyatakan stabil punya tag sendiri (stable-vX.Y), dan tag
  stable versi lama tidak pernah dihapus atau dipindah. Jadi beberapa versi
  bisa sama-sama bertanda stabil.

CARA PAKAI
  1. Buka game, login, berdiri di area farm (misal Divermon Lake).
  2. Klik dua kali  start-farm.cmd
     atau lewat cmd:  start-farm.cmd 120   (120 menit)
  3. Biarkan jendela hitam tetap terbuka. Tekan Ctrl+C untuk berhenti.
  4. Baris terakhir menampilkan ringkasan; detail ada di logs\farm-*.log

  TANPA BATAS WAKTU
    GUI (dw3-farm-gui.exe)
      Klik dua kali dw3-farm-gui.exe - tidak perlu jendela hitam/.cmd.
      Tampilannya seperti terminal Digivice DW3: panel navy, aksen cyan,
      tombol emas, meter HP/DS bersegmen, log aktivitas hidup.
        FARM / MANCING / 3LURE / OASIS : pilih mode sebelum start
        OASIS                      : mancing khusus Mobius Desert - Repel
                                     otomatis, pindah map saat Casts: 0,
                                     Kabur bila bertemu Plesiomon
        TRADE                      : jumlah jual +1/+5/+10/+50/+100/+1000;
                                     pilih lalu Enter/OK, bot mengirim panah
                                     kanan N kali di pasar tab Jual (sama
                                     dengan tombol + pada stepper Banyak)
        TAP JALAN                  : slider 40..400 ms, default 150
        DURASI                     : stepper menit, "tak hingga" = tanpa batas
        MULAI ... / HENTIKAN BOT   : satu tombol besar, berubah saat jalan
        LOG AKTIVITAS              : output bot + baris "masih berjalan"
        FOLDER LOG                 : buka folder logs\ di Explorer
      dw3-farm-gui.exe harus satu folder dengan dw3-farm.ps1
      (kalau ps1 tidak ada atau versinya lebih lama dari GUI, exe memakai
      salinan yang ditanam di dalamnya).
      Auto-update: saat GUI dibuka, cek rilis GitHub berjudul "(stable)"
      yang lebih baru; unduh exe baru via curl.exe, verifikasi ukuran + PE
      + SHA-256 digest GitHub, ganti exe setelah proses lama keluar, lalu
      jalankan ulang GUI otomatis. Offline / belum ada stable lebih baru
      = GUI lanjut jalan normal. Kalau bot sudah mulai sebelum unduhan
      selesai, update tidak memutus bot; GUI minta dibuka ulang nanti.
      Ikon taskbar memakai lambang DW3 sendiri (hexagon + diamond cyan).
      v2.5: HENTIKAN BOT ikut mengirim key-up untuk semua tombol bot,
      jadi karakter tidak lagi jalan sendiri setelah bot dimatikan.
      v2.47: mode Oasis. Mancing khusus danau Mobius Desert; saat bar
      minigame menunjukkan Casts: 0, bot memakai panah untuk pindah ke
      map paling atas lalu kembali ke map oasis dan danau berikon kail.
      Item Repel (1 h) dicari di tas (ikon + panel judul/keterangan) dan
      dipakai otomatis saat timer habis. Bila musuh Plesiomon terbaca,
      bot langsung memilih Kabur. Log di logs\oasis-*.log.
      v2.46: prioritas target battle. Saat ada lebih dari satu musuh, bot
      membaca hint di atas tombol Attack/skill (merah Disadvantage / hijau
      Advantage). Selama merah, bot memutar target dengan tombol Down
      sampai hijau (maksimal jumlah musuh - 1 percobaan), lalu menyerang
      seperti biasa. Semua perubahan v2.44 (mode Trade) dan v2.45
      (auto-update GUI) ikut disinkronkan.
      v2.45: auto-update GUI ke rilis "(stable)" terbaru lalu restart exe.
      v2.44: mode Trade - menu TRADE di GUI menampilkan pilihan jumlah jual
      +1, +5, +10, +50, +100, +1000. Setelah dipilih lalu Enter/OK, bot
      mengirim tombol panah kanan ke jendela DW3 Online sebanyak N kali
      (jeda ~105 ms), sama seperti menekan tombol + pada stepper Banyak di
      pasar tab Jual. Pasar dibuka manual; bot tidak memakai mouse, Z, atau
      Enter, berhenti sendiri setelah N tekan, dan mencatat kemajuan tiap
      25 tekan di logs\trade-*.log.
      v2.43: perbaikan 3Lure tidak membaca/memakai Triple Lure. Jendela
      berlebar ganjil membuat grid dan panel kanan tas bergeser 1 px
      sehingga ikon di posisi mana pun hanya cocok 223/422 piksel dan
      dianggap tidak ada. Offset tas kini dibulatkan floor dan
      pencocokan ikon + panel kanan mencoba pergeseran 1 px; posisi ikon
      tetap dicari di seluruh grid 10x6 dan judul + keterangan panel
      kanan harus cocok sebelum Z. Bila tombol I diabaikan saat transisi
      encounter, percobaan diulang 5 detik kemudian.
      v2.42: mode Farming 3Lure - farm A-D seperti biasa plus Triple
      Lure (1h) dari inventory. Timer durasi di bagian atas-tengah layar
      dibaca tiap frame field; selama timer masih aktif tas tidak
      dibuka dan item tidak dipakai. Saat timer sudah tidak aktif, tas
      dibuka, timer dicek ulang dalam bentuk redupnya, ikon Triple Lure
      dicari di seluruh grid 10x6 (posisinya boleh berubah), kursor
      dipindah dan diverifikasi tiap langkah, judul + keterangan panel
      kanan dicocokkan, lalu Z sekali. Kursor dikembalikan ke slot 1
      sebelum tas ditutup dan timer field dicek lagi. Gagal/ragu =
      jeda 5 menit, tidak spam, dan heal tetap memakai slot 1.
      v2.41: saat DS habis atau skill ditolak, kursor bar aksi dibaca dari
      bingkai sorot cyan/putih lalu digeser per langkah ke kiri melewati
      skill sampai serangan biasa (slot 1). Left tidak pernah dikirim dari
      slot 1, jadi kursor tidak membungkus ke Tukar/devolve/Kabur. Geometri
      bar memakai toleransi tan ketat agar latar gurun tidak dikira bar.
      Berlaku di battle farm dan mancing.
      v2.40: saat partner kena Bisu/silence, slot skill di bar aksi
      terbaca redup (7 atau 9 slot) dan bot hanya memakai serangan biasa:
      tidak menggeser atau mengulang skill, tidak devolve, dan frame
      gelap ditangani dengan serangan biasa. Skill kembali dipakai
      begitu slot menyala lagi; berlaku di battle farm dan mancing.
      v2.39: skill tetap dipakai walau bar DS telat tergambar; HP musuh
      yang turun ikut dianggap skill terpakai dan pembacaan diulang,
      jadi partner tidak turun ke serangan biasa padahal DS masih ada.
      v2.38: baris HP merah (HP rendah) di daftar PAKAI KE SIAPA? ikut
      dibaca, jadi semua digimon yang belum hijau diheal sampai penuh;
      satu baris bermasalah tidak lagi menghentikan baris lain.
      v2.6: layar MENANG!/level-up langsung ditutup (X, Z, X, I),
      tidak lagi tertahan puluhan detik di tampilan selesai.
      v2.10: berhenti macet berjam-jam di layar mati. Nama map di sudut
      kanan atas ikut terbaca saat battle, bot mengira sudah di field lalu
      menekan I di tengah pertarungan; tas terbuka, label aksi di bawahnya
      masih terbaca "siap", dan bot menekan X/Z ke layar itu ribuan kali
      tanpa ada yang berubah. Sekarang field hanya dipercaya kalau dua frame
      sepakat dan tidak ada label aksi, I tidak pernah dikirim kalau grid
      item tidak terlihat, heal yang gagal selalu menutup panelnya, satu Z
      tambahan dikirim kalau satu giliran tidak mengubah apa pun, dan
      pengawas macet menutup semua panel setelah 240 detik tanpa perubahan
      (-StallSeconds). Kabur dicoba ulang tiap 6 giliran selama HP di bawah
      30%, dan skill hanya dihitung terpakai kalau bar DS turun minimal 3%.
      v2.11: partner memakai skill, bukan basic attack terus. Giliran mulai
      dari skill terkuat (slot 3), dicoba dua kali; kalau dua giliran tidak
      menurunkan bar DS, bot geser satu slot ke kiri (slot 2) dan coba dua
      kali juga. Basic attack hanya kalau semua skill habis dicoba atau DS
      tidak cukup membayar. Slot dengan DS kurang tidak ditekan (slot 3
      butuh 17% bar, slot 2 butuh 7%), dan kalau bar DS naik lagi bot
      kembali ke skill terkuat. Atur dengan -SkillSlots "3,2" dan
      -SkillTries 2. Battle dari cast mancing memakai aturan yang sama.
      v2.12: berhenti macet saat partner kena bisu. Kalau skill ditolak,
      game memasang dialog dengan hint "Panah pilih  2/Enter konfirmasi",
      jadi tombol Z saja ditelan dan bot lama menekan Z terus tanpa ada
      yang berubah. Sekarang konfirmasi berlapis: percobaan 1-2 kirim Z,
      percobaan 3-4 kirim Z lalu Enter, percobaan 5+ kirim Z, Enter, lalu
      2; penghitung percobaan tidak lagi di-reset tiap empat detik.
      Eskalasi macet 20/40/60/80 detik (lepas tombol hantu, Tukar
      digimon, Kabur, siklus panel) memakai tangga konfirmasi yang sama
      dan menggantikan pengawas 240 detik. Sesudah 8 basic attack
      berturut-turut bot mencoba lagi skill terkuat (skill_reprobe),
      jadi status bisu yang habis langsung terpakai lagi. Enter/2 hanya
      dikirim di dalam battle, tidak pernah di field, supaya kotak chat
      tidak terbuka. Battle dari cast mancing memakai jalur yang sama.
      v2.13: berhenti macet karena kotak chat mencuri tombol. Kotak chat
      di kanan bawah bisa memegang fokus keyboard; selama fokus itu semua
      tombol bot masuk ke kotak (di klien asli tampak "adwsadwsadws..."
      sementara karakter diam dan HP/DS tidak berubah, 24 giliran tanpa
      satu skill pun terpakai). Urutan konfirmasi sekarang Z, lalu 2,
      lalu Enter - tanpa dialog Enter hanya membuka kotak chat - dan
      sesudah Enter kotak langsung ditutup dengan Esc; loop utama juga
      mengirim Esc lebih dulu kalau kotak terdeteksi berisi teks. Timer
      macet memakai HP|DS saja (lebar label yang berubah-ubah dulu
      me-reset timer sehingga tangga 20/40/60/80 tidak pernah jalan),
      label aksi minimal 20 px, satu frame field tidak lagi memicu
      perintah battle, dan tangga macet tidak lagi me-reset dirinya.
      Giliran sungguhan juga harus punya bingkai emas bar perintah
      (130-253 px saat giliran, 0 di 20 frame field); lantai pucat map
      Mushroom dulu terbaca "label 49-110 px" sehingga bot menekan
      V-Breath ke field kosong 86 kali dalam 95 detik.
      v2.14: berhenti membuang waktu di lantai pucat. Layar MENANG!
      dikenali dari judul putihnya, dan lantai map Mushroom ikut
      melewati ambang itu, jadi bot menekan Z berulang di field
      (261 panel_advance, 149 MENANG, 96 di antaranya masih punya HP
      terbaca - padahal panel hasil asli selalu hp=-1). Jalur cepat Z
      sekarang hanya dipakai kalau bar HP tidak terbaca, jadi tekan-Z
      palsu di field hilang tanpa mengubah jalur battle. Battle dari
      cast mancing memakai jalur yang sama.
      v2.15: heal benar-benar menyembuhkan. Bot dulu membuka tas,
      memilih Power Charge, menampilkan daftar partner, lalu menutup tas
      tanpa HP naik: gerbang "dialog target terbuka" mengukur kotak
      tetap 110x27 px yang hanya mengenai tepi atas kotak "PAKAI KE
      SIAPA?", jadi dialog asli terbaca 111 px di klien 955x693 dan
      tidak pernah mencapai ambang 250 - tombol "pakai" tidak pernah
      ditekan. Di farm-114225.log: 8 heal_fail, 0 heal berhasil, HP
      turun sampai 5%. Gerbang itu dibuang; bot menekan Z, menutup tas,
      membaca HP, lalu mengulang sekali dengan Enter (hint game
      "2/Enter pakai") kalau HP belum naik. CloseBag juga memutar Esc,
      tombol yang ditawarkan tas sendiri. Hasil live: heal 25%->44%,
      44%->63%, 33%->52%, heals=3 heal_failed=0.
      v2.16: berhenti men-devolve digimon dan berhenti menyerah pada skill.
      Saat bisu, rung beku 40 s menekan X, empat Right, Z - slot 5 "Tukar" -
      dan di klien asli itu men-devolve partner aktif, jadi moveset menyusut
      dan sisa battle hanya basic. Rung itu dibuang; 40 s beku sekarang
      langsung Kabur. Keluhan "DS penuh tapi cuma basic" punya dua sebab:
      bacaan DS 750 ms sesudah tekan skill sudah dianggap gagal padahal biaya
      belum terpotong (farm-122717.log: VBreath ds2=85 dua kali, skill_shift,
      lalu 8 basic di ds=85), dan probe ulang baru setelah 8 basic (~24 s).
      Sekarang ada bacaan DS kedua 950 ms kemudian, probe ulang setelah 3
      basic dengan jeda berlipat sampai 24 dan kembali ke 3 tiap satu skill
      menyala, lantai DS 5% (bukan 17%/7% yang persis biaya V-Breath/Hammer
      Punch - "Shining V Force 199 DS" terhadap pool 1600 hanya 12% jadi
      ditolak), dan biaya per slot dipelajari dari cast pertama yang berhasil.
      Battle dari mancing lewat blok yang sama. Sandbox: normal
      VBreath x6, HammerPunch 1, basic 6, ds_left 2%, stall 0, shift 0;
      Grey3 shift 1 lalu HammerPunch x9; GreySkill shift 3 tanpa macet;
      Silent refused 3, D2 3, shift 2, tanpa devolve; Fish memakai skill;
      Field W=12 Z=0.
      v2.17: v2.16 ditarik - mesin kembali persis v2.15, patch skill/probe/
      devolve v2.16 dibuang - plus dua perbaikan yang terbukti dari
      farm-142116.log. Keduanya kode lama. (1) Gerbang "wide plate" (v2.11)
      menyebut label lebih lebar dari 130 ref-px sebagai panel hasil lalu
      menekan Z dan menyatakan bukan battle; di klien 955x693 label yang
      memuat nama skill panjang terukur 163 px ("Shining V Force 199 DS"),
      jadi bot berputar battle_start -> panel_advance 19 kali, 0 serangan,
      hp=51% terbaca terus, dan jam beku tak pernah jalan karena tiap putaran
      menghapus $inBattle. Panel hasil asli selalu hp=-1 (terukur sejak
      v2.14), jadi gerbangnya sekarang menuntut HP tak terbaca juga.
      (2) Gerbang chat (v2.13) menyala di 40*sx^2 = 21 px, sedangkan kotak
      chat yang tidak fokus sudah 28 px, jadi tiap putaran mengirim Esc - dan
      Esc di klien ini membuka MENU, sehingga bot membuka menu game di atas
      battle hidup (13x bright=28, unknown_screens=48, 0 serangan). Ambang
      jadi 60*sx^2: entri fokus kosong 34-39 px, teks diketik 304 px.
      Run live sesudah perbaikan: "BATTLE start hp=51% ds=85% plate=163" lalu
      VBreath slot=3 dan HammerPunch slot=2, chat_lock=0, unknown_screens=0.
      Sandbox: normal VBreath x5, HammerPunch x2, basic x4, stall 0, shift 0;
      Fish sama; Silent refused 3 confirm 9 shift 2; Field W=8 Z=0.
      v2.29: Tas tidak lagi disangka panel MENU: bot berhenti memutar Esc/Z di
      dialog "USE ON WHOM?". Log farm-183137 menunjukkan bot terjebak 257
      detik di layar tas (18:43:32..18:47:49) lalu mengulang pola sama mulai
      18:49:28: 366 baris, menu_close run=320 try=1 -> Esc dan panel_advance
      MENANG win=245 bergantian tiap detik, HP/DS tak pernah terbaca, tanpa
      heal dan tanpa MENANG. Baris pilihan item di tas adalah garis coklat
      datar yang sama dengan baris sorot panel MENU (run=320), dan banner
      "USE ON WHOM?" berisi teks putih di kotak WinTitle (win=245, di bawah
      534 milik panel hasil), jadi satu frame terbaca MENU dan frame berikut
      terbaca panel MENANG. InvPct >= 15 (satu-satunya sinyal yang tidak bisa
      dipalsukan panel ESC) sekarang mengirim frame tas ke CloseBag - Esc, X,
      I - sebelum aturan MENU jalan; X membatalkan "USE ON WHOM?" sehingga I
      berikutnya menutup tas. Jalur cepat MENANG kini menuntut invPct < 15,
      jadi Z tidak membuang item, dan $menuTries baru direset setelah 8 frame
      bersih berturut-turut (dulu satu frame bergantian membuat try selalu 1
      sehingga rung Z di detik ke-6 tidak pernah ditembak).
      v2.30: battle di medan bersalju dikenali. Run live farm-082106 berhenti
      di layar battle Snow Mountain yang menunggu tombol: command bar biru
      dengan baris "Run", gold=24 line=2 goldOk=false plaque=21, padahal HUD
      musuh 41-46 baris dan hint "Arrows choose 2/Enter confirm". v2.28/v2.29
      hanya percaya kerangka emas, jadi 5 menit panel_advance, satu heal_fail,
      dan no_battle 241 detik. Sekarang giliran dibuktikan kerangka emas ATAU
      hint 120-900 px HANYA kalau HUD musuh >=20 baris (giliran asli 216-313
      px; frame lapangan juga sempat mengukur hint 121-645 dengan HUD musuh
      0-5 baris, dan draf tanpa gerbang itu menyerang peta selama 3 menit).
      Bukti live 13 Des 08:44-08:51 (farm-084447, GUI v2.30): 5 battle,
      4 V-Breath memotong DS 97->73->51->27, 5 MENANG, 1 heal 44%->97%,
      0 heal_fail, 0 no_battle; frame lapangan TURN=false.
      v2.31: flee yang GAGAL tidak lagi final, MENANG dikenali di GuSlinger/
      Central Park, dan skill yang tersangkut di target-mode dilepas. Live
      10:06:00 layar menampilkan "Seraphimon gagal kabur!" pada hp=13; flag
      $fledThisBattle dulu menahan semua percobaan berikutnya, jadi bot
      menyerang di hp=2 sampai digimon mati (10:06:09 hp 2->97 = swap,
      Bearmon 0/4212 di panel MENANG). Sekarang flag di-arm ulang tiap turn
      selama HP <30% (cooldown 3 s, maks 4 percobaan, log try=N). Live
      10:18:51..10:21:40 giliran menampilkan "Battle Tomahawk 71 DS" dengan
      DS 0% dan status Bisu: 43 basic dengan hp=18 ds=1 e=0, lalu flush/
      kabur/panel/cycle semua gagal karena X hanya membatalkan prompt target
      dan Z membukanya lagi. Rung 60 s sekarang menekan Left + Z; diuji
      manual: satu Left memindah cursor ke "Serang" dan Z mendaratkan 3605
      damage. Panel hasil terukur win=433 invPct=44, tas win=213 invPct=41,
      jadi gerbang lama "invPct < 15" memblokir MENANG dan tidak memisahkan
      tas; ambang baru win >= 450*sx^2 (323 di 1103; Snow Mountain 524).
      Heal membaca HP sekali lagi sebelum buka tas (heal_noop 41->41 di
      Central Park). Bukti live v2.31 (farm-102645 + farm-103030, 10:26:45-
      10:37:34): 8 battle_start, 13 MENANG (win 408..2205), 6 heal (17->36,
      36->54, 25->44, 39->57, 52->70, 34->53, 53->71), 0 heal_noop,
      1 flee try=1, 0 stuck_*, 0 no_battle. Fixture Snow Mountain 5/5
      TURN=true, GuSlinger gs_final TURN=true, semua frame lapangan false.
      Uji live Central Park 13:28-13:56 (farm-132816, GUI v2.31): 25
      battle_start, 62 MENANG, 9/9 VBreath memotong DS, 35 basic setelah
      DS 1%, 1 heal 52->70, 0 heal_noop, 0 stuck, 0 flee, HP terendah
      52%. Command bar teal (goldOk=false, hint=335, hudRows=26) diterima
      sebagai giliran; 45 frame hub hanya 2 TURN=true, keduanya battle.
      v2.33: heal Central Park ternyata tidak pernah memakai item, dan panel
      MENANG party Patamon terlewat 3 px. Soak farm-163840 (16:38:43-16:54:04,
      Patamon Lv 51 + Bearmon + Azumon) mencatat 4 heal_noop (27->27, 23->23,
      19->19, 19->19), party turun ke 19%, 20 flee, 0 serangan - dan tas tidak
      kehilangan satu item pun (region slot 1 identik, 0 dari 5500 piksel
      berubah). Sebabnya urutan tombol: I membuka tas, Z pertama hanya
      mengangkat item dan memunculkan dialog "PAKAI KE SIAPA?" (Patamon /
      Bearmon / Azumon), lalu Z kedua baru memakai item ke baris tersorot.
      v2.33 berhenti sesudah satu Z dan menutup tas, jadi item tidak pernah
      masuk; uji manual di dialog itu: satu Z = 782 -> 1782 HP (heal 1000).
      Sekarang Z kedua dikirim hanya kalau dialog benar-benar tampil, karena
      dialog TETAP terbuka sesudah item terpakai dan Z tanpa gerbang =
      double spend lama. Detektor HealDialog memindai band 0.375..0.480 W x
      0.38..0.48 H dan mengambil baris terpadat: dialog 116-118 px putih, tas
      biasa 20, lapangan 8, battle 15-37. Koordinat ref absolut dibuang karena
      dialog itu duduk 21 ref-px lebih rendah di tangkapan bot (1119x763)
      daripada di screenshot 1103x724 - kotak absolut lama membaca 110,
      sehingga gerbangnya sendiri yang memblokir heal. Cacat kedua: panel
      MENANG party ini terukur win=432, sedangkan gerbang v2.31/v2.32 menuntut
      435 (450*sx^2), jadi panel terlewat 3 px dan bot masuk siklus Z lambat;
      ambang sekarang 380*sx^2 = 368 (44 px di atas tas terlebar 324, 64 px di
      bawah panel tersempit 432). Sisa v2.33: heal hanya dibuka kalau dua
      capture segar 400 ms sama-sama di bawah HealBelow (satu frame pernah
      membaca 41 pada bar 93%), satu item per heal tanpa retry, verifikasi
      pasca-minum 6 bacaan x 700 ms, heal_noop hanya menjeda heal 5 menit
      (healOffUntil) bukan mematikan untuk sisa run, swap dan kabur sama-sama
      menuntut >=2 bacaan rendah di ring 6 frame. Bukti live: farm-170155
      (17:01:57-17:15:37) 16 battle_start, 44 MENANG (win=536), 9/9 VBreath
      memotong DS, 1 HammerPunch, 19 basic, HP terendah 40%, 0 flee, 0 swap,
      0 stuck_*, 0 no_battle; farm-171942 (17:19:44-17:33:30) 10 battle_start,
      27 MENANG, 5/5 heal (36->60, 44->65, 48->72, 52->78, 36->60),
      0 heal_nodlg, 0 heal_noop, 0 heal_fail, 0 flee, 0 swap, 0 stuck_*,
      HP terendah 36%, dengan tas 29 -> 24 = tepat satu item per heal.
      VBreath 0 di run kedua bukan regresi: DS party itu 2% sepanjang soak,
      jadi tangga turun ke basic (21 baris, tidak menumpuk).
      Bukti v2.33 di dua map lain (GUI v2.33): Snow Mountain farm-175633
      (17:56:39-18:10:49) 18 battle_start, 36 MENANG, 7/7 VBreath memotong DS
      (DS pulih dari 0%), 2 HammerPunch, 25 basic, 3/3 heal (47->72, 53->78,
      45->70) dengan tas 24 -> 21, HP terendah 45%, 0 heal_noop/flee/swap/
      stuck/no_battle, 2 heal_fail "inventory did not open" yang tidak
      membuang item dan pulih pada percobaan berikutnya. GuSlinger 1F
      farm-182129 (18:22:08-18:35:29) 18 battle_start, 49 MENANG (win=536 /
      2116), 12/12 VBreath, 2 HammerPunch, 31 basic, 4/4 heal dengan tas
      123 -> 119, HP terendah 45%, 0 heal_fail/heal_nodlg/heal_noop/flee/
      swap/stuck/no_battle. Verdict v2.33: GuSlinger 9.8, Central Park 9.7,
      Snow Mountain 9.6 (dua buka tas gagal). Catatan angka tas: nilai di tas
      bisa cache basi - pernah tampil 90 padahal server 29, dan 21 padahal
      server 123 - jadi akuntansi item hanya sah kalau frame sebelum/sesudah
      diambil dengan cara yang sama dan dicocokkan dengan jumlah baris heal.
      v2.32: party tidak lagi mati diam-diam di Snow Mountain. Soak v2.31
      14:02-14:26 (farm-140202) mencatat 2 digimon hilang tanpa jejak:
      14:21:14 "heal 19->97" sebenarnya swap setelah mati, dan 14:23:44
      heal_noop 16->16 membakar dua Super Charge (tas masih 110) untuk lead
      16% yang tetap 16% lalu mati di 14:24:28 (16->97). Kabur tidak pernah
      terpicu karena hpLowRuns >=2 menuntut bacaan kedua. Sekarang: HP <20%
      langsung Kabur pada bacaan pertama (20-30% tetap dua bacaan), satu
      heal_noop mematikan heal untuk sisa run, dan kematian dicatat sebagai
      swap (jendela 6 bacaan keluar dari rentang rendah), bukan heal. Akar
      kedua: bar party klien ini bergantian dua kotak tiap frame (24, 97,
      24, 97 selama dua menit), jadi turnKey berubah tiap frame, jam beku
      tak pernah 20 detik, dan tangga unstick tak pernah jalan - run
      14:29-14:42 berakhir 73 basic di ds=1 dengan e=561 tidak bergerak dan
      0 baris stuck_*. Kunci jam sekarang butuh dua bacaan identik sebelum
      reset (keyCand/keyCandRun). Bukti live v2.32 (farm-144922, 14:49:39-
      15:02:13, GUI v2.32): 21 battle_start, 37 MENANG, 12/12 VBreath
      memotong DS, 2 HammerPunch, 17 basic, HP terendah 43%, 0 swap,
      0 stuck_*, 0 heal_noop, 0 no_battle, 0 basic di ds=1.
      v2.28: tebing Shell Beach tidak lagi dipalsukan jadi battle. v2.27
      menuntut kerangka emas + plakat gelap, dan itu masih lolos: run GUI live
      farm-133155 pukul 13:32 berdiri dekat tebing dan mencatat 30 basic dengan
      e=14, gold=115, plaque>=22 - tebing di belakang pagar membuat band probe
      gelap. Giliran sekarang juga wajib membawa HUD musuh (EnemyHud: baris
      dengan run panel maroon 42,8,16 sepanjang 70+ px di daftar kanan atas;
      terukur di 1121x691: lapangan 0-1 baris, battle asli 5-69 baris). Warna
      panel tidak berubah saat HP turun, jadi detektor ini tetap benar walau
      isi bar sudah kuning. Uji live sesudah gerbang: battle_start + basic
      e=1039 -> 523, MENANG 8x, 0 stuck, 0 basic di lapangan (dw3-live227g,
      verdict LULUS). Konfirmasi giliran tetap Z, Enter dilarang.
      v2.27: Lapangan bergaris emas tidak lagi diserang, dan battle tidak lagi
      ditinggal di detik ke-40. Pagar emas Shell Beach masuk ke band command
      bar dan terbaca satu run 71..204 px, jadi bot mengira sedang battle lalu
      menekan basic berulang tanpa musuh: tidak pernah ada MENANG, hp=97 ds=1
      beku, karakter diam (farm-101323, live 10:47). Kerangka emas sekarang
      wajib disertai plakat gelap di bawahnya (BarPlaque; bar asli 29-40%,
      lapangan 10-15%, ambang 22), jadi lapangan kembali dilewati walker. Jam
      beku juga tidak lagi hanya memantau HP/DS: basic attack tidak mengubah
      keduanya, jadi battle sehat terbaca beku (live 10:41: 33 basic di
      hp=97 ds=1, Kabur di detik ke-40, tanpa MENANG). Sekarang isi bar HP
      musuh ikut dihitung (EnemyHp; live 1548 -> 1032 -> 516 -> 0 saat tiap
      musuh mati), jadi setiap pukulan yang mendarat mereset jam beku.
      Konfirmasi giliran tetap Z (diuji live: 2 tidak menutup perintah Run, Z
      berikutnya mengakhiri battle); Enter tetap dilarang. Uji hint row dihapus
      dari turnReady (dialog bisu sudah ditangkap inBattle + plate 1..3) dan
      panel MENANG mereset inBattle.
      v2.26: Enter dihapus dari semua aksi, konfirmasi giliran pakai Z. Klien
      terbaru menulis hint "Z/Enter", dan v2.24 mengirim Enter. Di klien ini
      Enter membuka kotak free chat; kotak itu memegang fokus keyboard dan
      semua tombol bot sesudahnya masuk ke kotak, jadi giliran menggantung
      (pola yang sama dengan bug v2.13). Sekarang konfirmasi serangan, dialog
      status/bisu, "pakai" item, dan siklus tangga macet semuanya menekan Z
      (VK 0x5A, scan 0x2C), dengan digit 2 sebagai rung kedua. Aturan ditulis
      di AGENTS.md dan dijaga scripts/check-keys.ps1: build-gui.cmd membatalkan
      build kalau masih ada 0x0D di kode.
      v2.25: bar HP akhirnya terbaca, jadi bot berhenti menyerang di HP 24%
      dan Power Charge benar-benar diminum. Uji "oranye" v2.22 (R>=200 dan
      B<=80) dipakai membuang bar EXP, tapi isi bar HP ternyata kuning
      255,216,74 dan ikut lolos uji itu (isi EXP 255,156,28). Frame HP dibuang
      dan frame DS dicatat sebagai HP: pada klien 919x740 layar menampilkan
      HP 1401/5816 (24%) dan DS 364/829, engine membaca hp=66 ds=-1. Bot
      menyerang di HP 24% dan tidak pernah minum Power Charge (ambang heal 55,
      ambang kabur 30 tidak pernah tercapai karena HP palsu selalu 66-67).
      Sekarang uji oranye juga menuntut G<=190: frame yang sama terbaca 23/66,
      dan heal langsung bekerja (08:11:26 heal 23 -> 41, 08:11:57 heal 41 -> 59,
      lalu field HP 5636/5816 = 97%). Tiga pengaman ikut masuk: frame yang
      HUD-nya tiba-tiba mengecil (cb 731 -> 563 saat fade) tidak dianggap panel
      lagi; chat_lock butuh dua frame cerah berturut-turut dan dilarang saat
      panel MENANG/MENU terbaca; HP rendah butuh dua bacaan sebelum Kabur dan
      selama menunggu konfirmasi bot tidak menyerang. Sandbox: NORMAL 7-10
      giliran (Enter saja, Z=0), -Field dan -PaleField 0 giliran, -Silent
      refused=3 lalu turun skill, -ChatTrap pulih sekali Esc, -Menu menu_close=1,
      -NoPlate dan -WidePlate menyerang normal.
      v2.24: giliran battle benar-benar tereksekusi, dan peta kosong tidak
      lagi diserang. (1) Konfirmasi serangan ternyata Enter, bukan Z: hint bar
      perintah berbunyi "Panah pilih 2/Enter konfirmasi". Live pada peta luar
      angkasa level 55, Z membiarkan "Serang" terbuka dengan musuh tetap
      5600/5600 selama satu menit (log 06:28-06:29 memposting VBreath/
      HammerPunch/basic tiap 3 detik, HP musuh tidak bergerak), angka 2 pukul
      06:30:10 juga tidak mengubah apa pun, dan Enter pukul 06:30:45
      memainkan "V-mon menyerang!" dengan 569 damage, target turun ke 5931.
      Sekarang giliran dikirim dengan Enter. (2) Label aksi diukur dari
      piksel glyph tan-nya, bukan dari bentangnya: di GuSlinger 1F lantai
      pucat membuat bentang terbaca 75 px sehingga v2.23 menghabiskan 25
      menit menyerang peta kosong (farm-054236: 483 baris basic, HP 88 -> 97,
      DS 1, MENU dibuka tiap 3 detik). TanLabel menghitung glyph tan
      (R>=190, G>=150, B<=160) di band yang sama: lapangan 11..36 px, bar
      perintah asli 1016..1717 px, submenu item 315 px. Ambang 300*sx^2.
      (3) Kalau 120 detik tidak ada battle, log menulis baris no_battle
      supaya jelas karakter diparkir di zona aman, bukan bot hang. Bukti
      sandbox: NORMAL 11 giliran (6 VBreath + HammerPunch + 4 basic,
      beberapa x Enter), -Field 0 giliran, -PaleField 0 giliran, -NoPlate 11
      giliran. Live v2.24 di GuSlinger 1F (180 s): 6 battle_start, 7 VBreath,
      2 basic, 1 heal (hp 48 -> 61), 8 MENANG, 0 stuck_cycle, 0 menu_close,
      0 chat_lock, 0 baris basic di lapangan.
      v2.23: panel MENU tidak lagi mengunci bot. Bot dulu mengirim Esc tiap
      3-4 detik di GuSlinger 1F (log 00:23:13..00:23:43, "CHAT entry was
      focused (bright=71)") dan Esc di klien ini membuka MENU (Lanjutkan /
      Pengaturan / Kembali ke layar judul / Tutup game), jadi bot berputar di
      panel itu dan tidak pernah bertarung. Probe chat v2.13 membaca kotak di
      kanan bawah, sedangkan jendela chat dipindah ke kiri bawah, jadi probe
      itu mengukur lantai GuSlinger. Kecerahan tidak bisa dipakai lagi: Esc
      sekarang hanya dikirim kalau 6 detik tidak ada perubahan, dan panel MENU
      dikenali dari baris pilihan yang disorot - satu garis coklat 254 px pada
      7 baris berturut-turut, sedangkan run terpanjang di lapangan 39 px, di
      battle 0 px, di tas 2 px. Sandbox -Menu: menu_close=1 lalu 13 giliran
      normal; -Menu -Field: menu_close=1 lalu field_walks=11; -Field dan
      -PaleField menu_close=0 dengan 0 serangan; -ChatTrap tetap pulih.
      v2.22: DS akhirnya terbaca. HpDs mengambil dua frame emas pertama di
      kolom kiri dan menyebutnya HP lalu DS. Saat DS hampir habis barnya hanya
      menggambar 1 px isi, aturan lama menuntut 2 px, jadi bar EXP di bawahnya
      yang dilaporkan sebagai DS. Live 21:00 layar menampilkan HP 5108/5418,
      DS 4/525, EXP ~69% sementara engine membaca hpds=91/69; karena
      $ds -ge $need selalu benar, bot menghabiskan giliran mencoba cast tanpa
      DS (baris skill_shift, lalu basic). Sekarang bar EXP dikenali dari isinya
      yang oranye (R>=200 dan B<=80) dan DS kosong boleh 1 px: frame yang sama
      terbaca 91/1, battle live 21:02 (HP 25784/27349, DS 9/1295) terbaca 92/1.
      v2.21: bot berhenti menyerang peta kosong. v2.20 menganggap "kerangka
      emas bar perintah + HUD party = battle", dan anggapan itu salah di
      GuSlinger 1F: lantainya pucat sehingga band probe terbaca bar=3020, dan
      cincin lantai yang menyala terbaca gold=90/72, padahal tidak ada bar
      perintah sama sekali. Bot lalu bertarung dengan peta kosong - run
      farm-195425 mencatat 33+ baris basic dengan hp=97 ds=67 tidak berubah.
      Sekarang yang dihitung hanya garis emas terpanjang pada satu baris band
      (BarGoldLine): 112 px (live-now), 196 px (live-216-now), 172 px
      (dw3-live2) di frame battle macet, sementara tidak ada satu baris pun di
      frame lapangan yang melewati 12 px (live5 = 12 px, field1616 = 0).
      Bukti sandbox -PaleField (lantai pucat + cincin emas + HUD terbaca,
      tanpa bar perintah): v2.20 menghabiskan 15 giliran palsu, 8 basic, 7
      serangan palsu; v2.21 mencatat 0 serangan, 0 baris log, field_walks=76 -
      bot berjalan di lapangan seperti seharusnya. Regresi tidak berubah:
      Field field_walks=66, NoPlate 0 langkah field + skill_fired=7, normal
      skill_fired=7, Grey3 skill_fired=11, Silent refused=4 chat_lock=1,
      WidePlate dan Fish sama, unknown_screens=0 di semua kasus.
      v2.20: battle tanpa label tidak lagi dianggap lapangan. Run live
      farm-190320 diam dari 19:17:07 sampai 19:24:11 - tujuh menit, nol baris
      log - berdiri di layar battle yang sudah selesai. Frame itu terbaca
      map=955..1007 (header map menembus HUD battle), plate=0, gold=134,
      hp=90 ds=5; aturan lama "header map = lapangan" membuat bot menyimpulkan
      lapangan lalu menekan W/A/S/D ke layar battle, jadi giliran tidak pernah
      selesai. Kerangka emas bar perintah plus HUD party hanya ada di battle
      (emas terukur 0 di setiap frame lapangan, HUD party hanya muncul saat
      battle), jadi pasangan itu sekarang dihitung sebagai giliran walaupun
      label aksinya tidak terbaca. Satu X lalu Z manual membebaskan layar ini,
      dan itulah yang kini dilakukan bot sendiri.
      Jalur panel juga tidak lagi berputar tanpa ujung: bot mengayun X/Z/X/I
      tanpa tangga sendiri, dan di run ini naik sampai "Z step 382" (246 baris
      panel_advance, hp=11 ds=5 tidak berubah dari 19:26 sampai 19:35) di layar
      yang hint-nya bertulis "Panah pilih 2/Enter konfirmasi". Sekarang layar
      pertarungan yang hp|ds-nya tidak berubah 20 detik diserahkan ke tangga
      tak terbatas yang sama, dan tangga konfirmasi berhenti memanjat di 20
      detik supaya rung Left/Enter/2/Right, siklus Esc, dan penyegaran
      180 detik yang jalan.
      Bukti sandbox -NoPlate (kerangka emas + HUD, label 0 px): sebelum
      perbaikan 82 langkah field, 0 tombol, 0 giliran; sesudahnya 0 langkah
      field, VBreath x6 + HammerPunch, unknown_screens=0 - identik dengan
      giliran normal. Regresi sama: Field field_walks=71 tanpa serangan,
      Silent refused=5, Grey3 HammerPunch x12, WidePlate dan Fish sama.
      v2.19: tangga macet tidak pernah habis lagi. Log farm-152029.log punya
      3820 baris "basic" antara 17:15 dan 18:31 dengan hp=29 ds=4 tidak pernah
      berubah, dan tangkapan layar menunjukkan kursor berhenti di "Tukar":
      setiap X membatalkan daftar tukar yang baru dibuka Z, jadi tidak ada
      giliran yang selesai dan 76 menit run itu hangus. Sebabnya tangga beku
      v2.18 berhenti di rung 80 detik, lalu tiap putaran berikutnya jatuh ke
      tangga serangan dan menekan X+Z ke layar yang sama.
      Sekarang rung = detik beku / 20 tanpa batas, dan tiap rung di atas 80
      detik menekan tombol yang belum dipakai: Left menarik kursor yang
      berhenti di daftar perintah kembali ke slot 1, Enter dan 2 menjawab hint
      "Panah pilih 2/Enter konfirmasi", Right memajukannya. Lewat rung Kabur
      (40 s) tangga serangan dilewati total, dan setiap 180 detik frame
      dibuang lalu disegarkan seperti start baru. Rung lama tetap: 20 s lepas
      tombol hantu + Enter + 2, 40 s Kabur, 80 s siklus panel.
      Bukti sandbox -GreyAll (frame yang menelan semua tombol): 45 basic
      dalam 130 detik sebelum perbaikan, sesudahnya 9 basic yang semuanya
      sebelum rung 40 detik dan 0 sesudahnya, urutan log stuck_flush ->
      stuck_kabur -> stuck_panel -> stuck_cycle -> stuck_reset. Regresi sama:
      normal skill_fired=7 (VBreath x6 + HammerPunch), Silent refused=4,
      Grey3 HammerPunch x11, Fish sama dengan farm.
      v2.18: tiga permintaan battle v2.16 kembali, tanpa freeze. Freeze v2.16
      bukan patch battle-nya - itu gerbang wide plate v2.11 yang sudah
      dibetulkan di v2.17 - jadi v2.18 = v2.17 + patch battle.
      (1) Cuma basic walau DS penuh: skill dinyatakan mati dari SATU bacaan DS
      750 ms sesudah tekan, sebelum biaya tergambar, dan dua bacaan begitu
      menjatuhkan tangga ke basic selama sisa battle. Sekarang ada bacaan
      kedua sekitar 1 s kemudian, lantai DS 5% (bukan biaya V-Breath 17% yang
      menolak "Shining V Force 199 DS" = 12% pada pool 1600), probe ulang slot
      teratas setelah 3 basic dengan jeda berlipat sampai 24, dan biaya per
      slot dipelajari dari cast pertama yang benar-benar memotong DS.
      Bukti live: 14:52:14 BATTLE start hp=56% ds=97% lalu VBreath slot 3 ->
      ds2=85 (12%), skill_fired=1.
      (2) Tukar men-devolve: rung beku 40 s mengirim X, empat Right, Z,
      konfirmasi; di klien asli itu tidak menukar partner tapi men-devolve
      digimon aktif, dan moveset menyusut itulah sebab giliran berikutnya
      hanya basic. Rung dibuang, 40 s beku langsung Kabur (stuck_tukar = 0,
      terbukti 14:51:45 STUCK 40s frozen -> Kabur).
      (3) Battle dari mancing memakai blok --- battle turn --- yang sama, jadi
      kedua perbaikan berlaku di sana (-Fish: VBreath x6, sama seperti farm).
      Sandbox: normal VBreath x6, HammerPunch x1, basic x3, stall 0, shift 0;
      Fish sama; Silent refused 3; Grey3 turun ke HammerPunch tanpa macet.
      v2.7: bar mancing dikenali dari rangka biru + blok lavender + zona
      hijau, Space hanya ditekan saat kursor di zona hijau, dan layar
      battle tidak lagi disalahartikan sebagai bar mancing.
      v2.9: lebar bar diukur dari cluster warna widget terpanjang (UI biru
      lain tidak lagi membuat bar ditolak) dan zona tangkapan boleh hijau,
      abu-abu, atau kuning, bukan hanya hijau. Bot menekan Space berulang
      (maksimal 4x) selama bar masih terbuka karena satu ikan sering butuh
      dua tekan, dan tekan di ujung kiri bar dilewati. Cast berikutnya
      hanya menunggu 2 detik setelah bar tutup. Log reel menulis zone=,
      run=, bar=, dan try= supaya mudah diperiksa.
      v2.8: bar mancing dicari di seluruh layar (bar mengikuti posisi
      karakter), jadi tidak lagi berhenti dengan "fish no hook" saat bar
      muncul di tepi kanan/kiri. Syarat blok lavender dihapus (tidak semua
      cast punya blok itu); bar cukup dikenali dari rangka biru + trim cyan
      + zona hijau + kursor putih/abu. Cast dicoba ulang tiap 25 detik
      kalau ikon kail tertutup HUD.
      Build ulang: build-gui.cmd (csc.exe bawaan Windows, tanpa install).
    Klik dua kali start-farm.cmd = jalan TERUS sampai Anda menutup
    jendela bot atau menekan Ctrl+C. (Versi lama berhenti sendiri
    setelah 60 menit; itu timer, bukan crash.)
    Batas waktu opsional:
      start-farm.cmd 120             farm 120 menit
      start-farm-fish.cmd 480        farm + mancing 8 jam
      start-farm.cmd 0               tanpa batas (sama seperti tanpa angka)
      dw3-farm.ps1 -Seconds 0        langsung ke mesin bot, tanpa batas
    Kalau game ditutup lalu dibuka lagi, bot mencari ulang jendela
    DW3 Online sendiri (~4 detik) dan lanjut.

MODE MANCING (start-farm-fish.cmd)
  1. Jalan manual sampai berdiri di tepi air / dermaga, sampai ikon
     KAIL (biru pucat dengan garis putih, bergoyang di atas digimon)
     benar-benar muncul. Kalau ikon itu belum ada, minigame tidak
     akan jalan dan bot tidak akan memaksa.
  2. Klik dua kali  start-farm-fish.cmd
     atau lewat cmd:  start-farm-fish.cmd 120   (120 menit)
  3. Bot menahan posisi di titik itu (tidak mengembara, hanya geser
     W/S 150 ms tiap 8 detik supaya sesi tidak idle), memantau ikon
     kail, lalu:
       ikon kail terlihat -> Space (lempar kail)
       bar "Lemparkan" muncul -> Space HANYA saat kursor putih berada
         di zona HIJAU (dua frame berturut-turut, karena gambar
         tertinggal 1-2 frame dari kenyataan), lalu pertarungan
         diselesaikan seperti mode farm biasa
       satu lemparan = satu tekanan (ada jeda 2,5 detik) supaya tidak
         menekan dua kali dan membuka ulang minigame
  Hasil di ringkasan: fish_casts (lemparan) dan fish_reels (tekanan).

UKURAN JENDELA (tidak lagi dipatok 1300x815)
  Bot mengukur sendiri jendela game setiap kali mengambil gambar:
    - Panel HP/DS  : menempel kiri-atas, tidak ikut di-scale game
    - Judul peta   : menempel tepi kanan
    - Bar perintah : di tengah, menempel dasar area gambar
    - Panel dialog : di tengah area gambar
  Jadi ukuran/D PI layar lain tidak perlu disetel ulang. Yang perlu:
  jendela game JANGAN diubah ukurannya SAAT bot berjalan (koordinat
  diukur ulang tiap frame, tapi game sendiri bisa salah gambar bila
  di-resize di tengah pertarungan).

  Catatan hasil uji: terbaca dan berjalan di 1300x815, 1616x939,
  1067x718, dan 1015x641. Pada jendela 1000x1100 game tidak menggambar
  bar perintah sama sekali (cacat UI game), jadi ukuran itu tidak bisa
  dipakai. Panel HP/DS dan bar perintah diukur dari tinggi area gambar;
  judul peta dan panel dialog dari lebar/tepi.

SYARAT
  - Jendela game JANGAN di-minimize (kalau minimize, gambar jadi hitam).
    Bot mendeteksi ini, mencoba memunculkan jendela tanpa merebut fokus,
    dan berhenti mengirim tombol selama buta.
  - Jangan menekan tombol saat bot jalan. Input keyboard asli akan
    bercampur dengan input bot.
  - JALANKAN HANYA SATU BOT. Dua bot pada saat bersamaan sama-sama
    mengirim X/Right/Z, jadi slot perintah meleset ke Tukar/Kabur dan
    digimon berganti-ganti tanpa kendali. Tutup dulu jendela bot lama.

YANG DILAKUKAN BOT
  - Field (bar perintah tidak ada): tap pendek A,D bergantian
    masing-masing 150 ms (bisa disetel -StepMs 40..400). Karakter
    bergoyang di tempat, tetap di posisi awal, tanpa W/S.
  - Battle (bar perintah ada): tiap giliran HP/DS dibaca dulu, baru
    memilih aksi:
      * partner Bisu/silence (slot skill redup) -> Serang (basic).
      * HP di bawah batas aman -> basic saja (biar selamat tanpa DS).
      * skill terkuat yang DS-nya cukup -> V-Breath / Hammer Punch.
      * DS tidak cukup / skill ditolak -> geser ke kiri ke skill
        berikutnya, lalu Serang (basic) kalau semua tidak bisa.
    Pemilihan slot dengan membaca bingkai sorot slot (cyan/putih),
    bukan menghitung lebar teks: kursor digeser satu langkah Left ke
    slot tujuan; Left tidak pernah dikirim saat sudah di slot 1.
    Tukar/devolve/Kabur tidak pernah dipilih oleh logika giliran.
  - HP < 55% di luar battle: I (tas) -> Z (pilih Power Charge) ->
    Z (pakai ke semua digimon yang belum hijau) -> X/I sampai tas
    tertutup. HP sesudah dibaca ulang beberapa kali (bar bisa telat
    satu-dua frame). Terbukti +500 HP.
  - HP < 30% DI DALAM battle: bot kabur (kursor digeser ke slot
    terakhir Kabur, Z) alih-alih melanjutkan. Mati dikenai biaya BIT
    dan memaksa ganti digimon, jadi kabur selalu lebih murah. Terbukti
    jalan di uji 14:59 (HP 20% -> keluar battle -> memancing lagi).
  - Panel MENANG / level-up: Z untuk lanjut.
  - Layar tak dikenal (tas/dialog/panel): tombol diputar X, I, X, Z.
    X membatalkan dialog, I menutup tas, dan Z selalu didahului X
    sehingga Z tidak pernah mengonfirmasi dialog kedua.

CATATAN DS
  DS hanya dipakai untuk skill dan TIDAK pulih sendiri di lapangan
  (diuji diam 45 detik: HP/DS tidak naik). DS pulih saat level-up atau
  saat digimon berganti. Jadi setelah DS habis bot otomatis main
  serangan biasa sampai DS terisi lagi. Ini aturan game, bukan bug.

CATATAN ITEM DI DALAM BATTLE
  Slot 6 (Item) di dalam battle memang ada dan berisi "Super Charge
  +1000 HP", TAPI bot TIDAK memakainya otomatis. Nama item berwarna
  tan (bukan putih) dan tidak bisa diverifikasi mesin tanpa OCR; salah
  konfirmasi bisa membuang item langka. Penyembuhan tetap lewat Power
  Charge di luar battle.

BATASAN
  - Ramuan hanya bekerja di luar battle. Di dalam battle bot tidak bisa
    menyembuhkan, jadi HP bisa turun tajam kalau pertarungan panjang.
    Mati dikenai biaya BIT.
  - Stok Power Charge terbatas; bot tidak berbelanja.
  - Angka BIT/EXP tidak dibaca dari layar (hanya HP/DS), jadi ringkasan
    tidak memuat pendapatan BIT.

FILE
  dw3-farm-gui.exe   GUI portable (Mulai Farm/Mancing, Stop, log aktivitas)
  dw3-farm.ico       ikon jendela + taskbar, ditanam ke exe
  dw3-farm.ps1       mesin bot (mode farm & mode mancing)
  start-farm.cmd     peluncur farm (klik dua kali = tanpa batas,
                     start-farm.cmd 120 = 120 menit)
  start-farm-fish.cmd peluncur farm + mancing (klik dua kali = tanpa batas)
  logs\farm-*.log    catatan tiap aksi: waktu, hp, ds, panjang nama aksi,
                     hp/ds sesudah aksi
  logs\fish-*.log    catatan sama untuk mode mancing
