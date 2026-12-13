# WIP v2.33 — Snow Mountain lulus, Central Park belum diverifikasi

Ditulis 13 Des 2026 15:55 sebelum device dimatikan. Lanjutkan dari sini.

## Status rilis

- **v2.32** sudah rilis (tag `v2.32`, commit `d95e416`, GitHub Release dengan
  `dw3-farm-gui.exe` + `dw3-auto-farm-v2.32.zip`). Jangan diubah.
- **v2.33** sudah dikerjakan dan di-build, **belum di-tag / belum di-release**
  karena soak Central Park belum selesai.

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

## Bukti yang sudah ada

| Run | Log | Hasil |
|---|---|---|
| Snow Mountain v2.32 | `farm-144922` (14:49:39-15:02:13) | 22 battle, 39 MENANG, 12/12 VBreath, HP min 43%, 0 swap, 0 stuck, 0 noop → **9.7/10** |
| Central Park v2.32 | `farm-150926` (15:09:27-15:24:29) | 12 battle, 35 MENANG, 4 heal, 2 swap palsu, HP min 18 (glitch) → **gagal**, dasar patch v2.33 |
| Central Park v2.33 (partial) | `farm-153256` (15:33:01-15:48:07) | 12 battle, 34 MENANG, 3 heal + 1 noop `3->3` (menyebabkan patch 2-4 di atas), 0 swap, 0 stuck |
| Central Park v2.33 (partial) | `farm-155047` (15:51:17-15:52:04) | baru 13 baris, tidak dipakai |

Verdict per map saat ini: GuSlinger **9.8** (v2.31), Central Park **9.7**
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
