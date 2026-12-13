# WIP v2.33 — Snow Mountain lulus, Central Park belum diverifikasi

Ditulis 13 Des 2026 15:55 sebelum device dimatikan. Lanjutkan dari sini.

## Status rilis

- **v2.32** sudah rilis (tag `v2.32`, commit `d95e416`, GitHub Release dengan
  `dw3-farm-gui.exe` + `dw3-auto-farm-v2.32.zip`). Jangan diubah.
- **v2.33** sudah **dirilis dan ditandai stabil**: tag `v2.33` (commit
  `1a10c0a`), tag `stable` (annotated, commit yang sama), GitHub Release
  `v2.33 ... (stable)` dengan asset `dw3-farm-gui.exe` +
  `dw3-auto-farm-v2.33.zip`.
- Verdict v2.33 satu versi: GuSlinger **9.8**, Central Park **9.7**, Snow
  Mountain **9.6** (semua di atas 9).

## Isi v2.33 (semua di `dw3-farm.ps1`, GUI `gui/Dw3FarmGui.cs`)

1. `heal` butuh **dua capture segar 400 ms** yang sama-sama di bawah
   `$HealBelow`. Satu frame bisa salah baca (Central Park 15:29:29: bar dibaca
   `hp=41` padahal HUD mencetak `HP 3064/3292` = 93%) dan tiap glitch membeli
   potion di party penuh.
2. **Satu item per heal**: retry item kedua dihapus. Bukti biaya: Super Charge
   slot 1 = **90** pada 15:48, padahal **110** pada 14:26 — ~20 potion habis
   dalam satu jam karena verifikasi pasca-minum under-read di HP rendah
   (`3 -> 3` di 15:45:16, padahal semenit kemudian 71%).
3. Verifikasi pasca-minum: **6 bacaan × 700 ms** (bukan 3 × 500 ms).
4. `heal_noop` hanya **menjeda heal 5 menit** (`$healOffUntil`), tidak
   mematikan heal untuk sisa run.
5. `swap` butuh **≥2 bacaan rendah** di window 6 frame, bukan satu.
6. Kabur kembali menuntut `$hpLowRuns -ge 2` (ring 6 frame); jalur "HP <20%
   Kabur pada bacaan pertama" dibuang karena satu frame glitch bisa kabur dari
   battle sehat.

7. **Konfirmasi target heal** (ditemukan 13 Des ~16:56, setelah soak
   `farm-163840`): `I` membuka tas, `Z` pertama hanya *mengangkat* item dan
   memunculkan dialog **`PAKAI KE SIAPA?`** (Patamon / Bearmon / Azumon).
   Item baru terpakai setelah `Z` **kedua** di dialog itu. Kode v2.33 berhenti
   setelah satu `Z` lalu `CloseBag`, jadi tidak ada item yang pernah dipakai —
   penyebab semua `heal_noop 27 -> 27`, `23 -> 23`, `19 -> 19` dan HP party
   turun sementara tas tidak berkurang sama sekali.
   Detektor baru `HealDialog` memindai band `0.375..0.480 W` x `0.38..0.48 H`
   dan mengambil baris terpadat: dialog terbuka **116-118** px putih, tas biasa
   **20**, lapangan **8**, frame battle **15-37**. Koordinat ref absolut dibuang
   karena dialog itu duduk **21 ref-px lebih rendah** di tangkapan bot
   (1119x763) daripada di screenshot 1103x724 — kotak absolut pertama membaca
   `110`, jadi gerbangnya sendiri yang memblokir heal (`heal_nodlg dlg=110`).

8. **Ambang panel MENANG `450*sx^2` -> `380*sx^2`**: panel party
   Patamon/Bearmon/Azumon terukur `win=432`, yaitu 3 px di bawah gerbang 435,
   sehingga panel hasil terlewat dan bot masuk siklus Z lambat. 380 ref-px =
   368 di klien ini (tas terlebar 324, panel tersempit 432).

## Verdict v2.33 (satu versi untuk ketiga map, GUI v2.33)

| Map | Log | Bukti | Skor |
|---|---|---|---|
| GuSlinger 1F | `farm-182129` (18:22:08-18:35:29) | 18 battle, 49 MENANG (`win=536`/`2116`), 12/12 VBreath, 2 HammerPunch, 31 basic, **4/4 heal**, tas **123 -> 119**, HP min 45%, 0 heal_fail/nodlg/noop/flee/swap/stuck/no_battle | **9.8** |
| Central Park | `farm-170155` + `farm-171942` (17:02-17:34) | 26 battle, 71 MENANG, 9/9 VBreath, **5/5 heal**, tas **29 -> 24**, HP min 36%, 0 flee/swap/stuck | **9.7** |
| Snow Mountain | `farm-175633` (17:56:39-18:10:49) | 18 battle, 36 MENANG, 7/7 VBreath (DS pulih dari 0), 2 HammerPunch, 25 basic, **3/3 heal**, tas **24 -> 21**, HP min 45%, 0 noop/flee/swap/stuck, **2 heal_fail** "inventory did not open" (tanpa item terbuang) | **9.6** |

Catatan yang dipakai untuk skor:
- `heal` dihitung sah kalau baris `heal` bertambah **satu** item di tas. Semua run
  v2.33 cocok: 3/3, 5/5, 4/4.
- Dua `heal_fail` Snow Mountain adalah **buka tas gagal** (`I` tidak membuka
  tas), bukan item terbuang: tas hanya turun 3 untuk 3 heal sukses, dan
  percobaan berikutnya berhasil. Ini satu-satunya alasan Snow Mountain 9.6.
- **Angka di tas bisa cache basi**: tampil `90` padahal server `29` (17:00),
  tampil `21` padahal server `123` (18:19). Nilai segar muncul sesudah satu
  item dipakai / sesudah tas dibuka-tutup lagi. Akuntansi item di tabel di atas
  memakai pasangan frame yang diambil dengan cara identik + jumlah baris `heal`.
- Run GuSlinger mulai dari DS 27% dan tetap 12/12 VBreath; run Central Park
  kedua mulai DS 2% sehingga turun ke basic (21 baris, tidak menumpuk).

## Bukti yang sudah ada

| Run | Log | Hasil |
|---|---|---|
| Snow Mountain v2.32 | `farm-144922` (14:49:39-15:02:13) | 22 battle, 39 MENANG, 12/12 VBreath, HP min 43%, 0 swap, 0 stuck, 0 noop → **9.7/10** |
| Central Park v2.32 | `farm-150926` (15:09:27-15:24:29) | 12 battle, 35 MENANG, 4 heal, 2 swap palsu, HP min 18 (glitch) → **gagal**, dasar patch v2.33 |
| Central Park v2.33 (partial) | `farm-153256` (15:33:01-15:48:07) | 12 battle, 34 MENANG, 3 heal + 1 noop `3->3` (menyebabkan patch 2-4 di atas), 0 swap, 0 stuck |
| Central Park v2.33 (partial) | `farm-155047` (15:51:17-15:52:04) | baru 13 baris, tidak dipakai |
| Central Park v2.33 (partial) | `farm-163840` (16:38:43-16:54:04) | 18 battle, 33 MENANG `win=408` (ambang panel baru 380 ref terbukti jalan), 0 VBreath/0 basic karena HP < 30% selalu kalah cepat oleh rung kabur, 4 `heal_noop`, 20 `flee`, HP 27→19, 0 swap, 0 stuck. Tas **0 px berubah** (90 → 90) = nol item terpakai → membuka cacat nomor 7 |

Catatan angka potion: angka di tas bisa **cache basi**. Frame 16:31 dan 16:55
sama-sama menampilkan `90`, lalu setelah satu item benar-benar dipakai (17:00)
client sync ke server dan menampilkan `29`. Selisih 110 (14:26) → 29 (17:00)
tetap nyata, tapi hitungan per-jam harus dari angka segar (ambil baseline
sesudah satu item dipakai atau buka/tutup tas dua kali).

Verdict per map saat ini (semua **v2.33**): GuSlinger **9.8**, Central Park
**9.7**, Snow Mountain **9.6**. Baris lama di bawah adalah riwayat build
sebelumnya.
(v2.31), Snow Mountain **9.7** (v2.32). Central Park dengan v2.33 **belum ada
angka**.

## Langkah berikutnya

1. Jalankan GUI v2.33 di Central Park, soak **15 menit**.
2. Periksa log baru (`$env:TEMP\dw3-auto-farm\logs\farm-*.log` terbaru):
   target `heal` tiap event naik dengan **satu** item, `heal_noop` 0,
   `swap` 0 kecuali benar-benar mati, `stuck_*` 0, `basic` di ds=1 tidak
   menumpuk, `MENANG` sebanding jumlah battle.
3. Hitung sisa Super Charge di tas (buka tas, slot 1) sebelum dan sesudah soak
   untuk membuktikan satu item per heal. Referensi: 90 pada 15:48.
4. Kalau lulus: tambah baris v2.33 di `README.md` + `README.txt`, build ulang,
   commit, `git tag v2.33`, push, lalu
   `gh release create v2.33 dw3-farm-gui.exe dw3-auto-farm-v2.33.zip`.
   (Zip: `git archive --format=zip --prefix=dw3-auto-farm/ -o dw3-auto-farm-v2.33.zip v2.33`;
   jangan commit zip-nya.)
5. Kalau gagal: baca penyebab di log, patch, ulangi.

## Catatan lingkungan

- Bot mati bersama device; tidak ada worker yang perlu dibunuh saat lanjut.
- Game harus di depan (window `DW3 Online`), GUI menerima Enter untuk mulai.
  **Jangan** pernah mengirim Enter ke window game (membuka free chat).
- Uji offline PNG wajib `[F17]::Prepare($bmp)` dulu.
- `$env:TEMP\check-hud.ps1` (TURN) dan `$env:TEMP\check-hp.ps1` (hp/ds/win/inv/menu/map)
  dipakai untuk membaca frame.
- `$env:TEMP\sampler.ps1` menyampel window game langsung lewat `[F17]::Cap`
  (60 detik, ~150 ms) dan menyimpan frame saat `hp < 55` — alat untuk membedakan
  salah baca bar vs HP benar-benar rendah.
