# Aturan repo dw3-auto-farm

Dokumen ini dibaca otomatis oleh agen AI (OpenCode) dan manusia di PC mana pun.
Tujuannya: setiap update, dari siapa pun dan PC mana pun, berakhir dengan tag
**dan** GitHub Release yang bisa di-download.

## Tombol game (WAJIB)

**Jangan pernah mengirim Enter / VK_RETURN (`0x0D`) ke window DW3 Online.**
Enter membuka **kotak free chat**. Kotak itu memegang fokus keyboard, lalu
semua tombol bot berikutnya masuk ke dalam kotak dan tidak pernah sampai ke
game, sehingga giliran menggantung. Itu bug v2.13 dan v2.24.

**Konfirmasi memakai Z**, juga saat hint bar perintah berbunyi
`Arrows choose  2/Enter confirm`. Diuji live 12 Des 2026: satu `2` (VK `0x32`)
tidak menutup perintah "Run" yang sedang menunggu, sedangkan Z berikutnya
mengakhiri battle. Enter tetap dilarang. Digit `2` hanya rung kedua di tangga
macet untuk dialog yang menjatuhkan Z.

- Konfirmasi giliran / dialog: `[F17]::Key($h, 0x5A, 0x2C, $false)`.
- Rung kedua: digit `2`, `[F17]::Key($h, 0x32, 0x03, $false)`.
- **Esc bukan pengganti Enter**: di klien ini Esc membuka panel MENU. Esc hanya
  dipakai untuk menutup kotak chat yang sudah terlanjur fokus.
- `gui/Dw3FarmGui.cs` boleh memakai `Keys.Enter` untuk tombol window GUI
  sendiri, tapi tidak boleh mengirim `0x0D` ke game.
- Penjaga: **`.\scripts\check-keys.ps1` wajib lolos**. `build-gui.cmd` sudah
  memanggilnya dan membatalkan build kalau `0x0D` muncul lagi di kode.
  Jangan menghapus panggilan itu, dan jangan melemahkan skripnya.
- Kalau suatu aksi terasa "butuh Enter", cari tombol lain (Z, `2`, X, panah)
  atau perbaiki logikanya. Menambah `0x0D` bukan solusi.

**Deteksi giliran: jangan percaya satu garis emas.** Pagar emas di lapangan
(Shell Beach) masuk ke band command bar dan sempat membuat bot menyerang
lapangan selama menit-menit (v2.27). Kerangka emas hanya dihitung giliran kalau
plakat gelap di bawahnya ikut terdeteksi (`BarPlaque >= 22`). Kalau mengubah
detektor itu, uji dulu di lapangan **dan** di battle asli, dan pastikan baris
`MENANG` muncul saat lawan benar-benar habis.

**Plakat gelap saja masih bisa palsu: wajib ada HUD musuh.** Tebing di
belakang pagar Shell Beach membuat band probe gelap, dan run GUI live 13:32
(`farm-133155`) mencatat 30 `basic` di lapangan dengan `e=14`, `gold=115`,
`plaque>=22`. Giliran sekarang menuntut juga `EnemyHud >= 2` - baris di daftar
musuh kanan atas yang memuat run panel maroon `42,8,16` sepanjang 70+ px.
Terukur di 1121x691: lapangan 0-1 baris, battle asli 5-69 baris. Warna panel
tidak berubah saat HP musuh turun, jadi detektor ini tetap sah walau isi bar
sudah kuning dan `EnemyHp` meleset.

**Jam beku wajib memantau HP musuh, bukan cuma HP/DS party.** Basic attack
tidak mengubah HP maupun DS party, jadi battle sehat terbaca "beku": v2.27
sempat `Kabur` di detik ke-40 dan tidak pernah `MENANG`. `EnemyHp` (isi bar HP
musuh di HUD kanan atas) yang dipakai sebagai sinyal giliran benar-benar
mendarat; live 3 musuh terbaca `1548 -> 1032 -> 516 -> 0`. Jangan hapus dari
`$key` jam beku tanpa menggantinya dengan sinyal progres lain.

**Baris hint boleh jadi bukti giliran, tapi hanya dengan HUD musuh yang kuat.**
Battle Snow Mountain menggambar command bar **biru** dengan baris `Run`, bukan
bingkai emas: live 13 Des `gold=24 line=2 goldOk=false plaque=21`, sementara
`EnemyHud=41..46` dan hint `Arrows choose 2/Enter confirm` = 216..313 px.
Baris hint saja tidak cukup - frame lapangan membaca 121..645 px dengan
`EnemyHud` 0..5 baris, dan draf tanpa gerbang mencatat `battle_start` berulang
`e=4` dengan DS yang tidak pernah turun. Karena itu klausa hint wajib
`$eHud -ge 20`; jangan menurunkannya tanpa uji live di lapangan **dan** di
battle bersalju.

## Rilis (WAJIB)

1. **Naikkan versi sebelum rilis.** Versi tinggal di dua tempat dan harus sama:
   - `gui/Dw3FarmGui.cs` → label `GUI vX.Y` di kanan bawah GUI.
   - `README.md` → baris baru di tabel riwayat versi, dan `README.txt` → ringkasan.
2. **Rilis hanya lewat skrip**, jangan commit + tag manual yang terpisah-pisah:

   ```powershell
   .\scripts\release.ps1 -Version 2.6 -Message "ringkasan perubahan"
   ```

   Skrip ini: cek label versi + baris changelog, build `dw3-farm-gui.exe`,
   commit, tag `vX.Y` (annotated), push `main` + tag, lalu membuat GitHub
   Release dengan dua aset.
3. **Setiap GitHub Release wajib punya dua aset:**
   - `dw3-farm-gui.exe` — aplikasi portable satu file.
   - `dw3-auto-farm-vX.Y.zip` — paket lengkap dari `git archive` tag tersebut.
4. **Catatan rilis dalam Bahasa Indonesia**, minimal: ringkasan perubahan dan
   cara pakai/unduh.
5. **Tag yang sudah ada tidak boleh dihapus atau dipindah.** Perbaikan setelah
   rilis = versi baru (`vX.Y+1`), bukan menimpa tag lama.
6. Setelah selesai, verifikasi:

   ```powershell
   git ls-remote --tags origin
   gh release list
   gh release view vX.Y --json url,assets
   ```

7. Untuk membuat/memperbaiki release dari tag yang sudah ada (tanpa commit
   baru), pakai `-Existing`:

   ```powershell
   .\scripts\release.ps1 -Version 2.4 -Existing
   ```

8. **Tanda stabil berlaku per versi dan tidak pernah dicabut.**
   - Rilis baru belum otomatis stabil. Status stabil hanya diberikan kalau
     pemilik proyek menyatakannya.
   - Setiap versi yang dinyatakan stabil mendapat tag annotated **baru**
     `stable-vX.Y` pada commit tag `vX.Y` (contoh: `stable-v2.41`), di-push ke
     `origin`, dan judul GitHub Release-nya diubah menjadi
     `dw3-auto-farm vX.Y (stable)`.
   - Tag stable versi lama dan tanda `(stable)` pada judul Release lama
     **tidak boleh dihapus, dipindah, atau ditimpa**. Versi stabil berikutnya
     cukup menambah tag `stable-vX.Y` baru, jadi beberapa versi bisa
     sama-sama bertanda stabil.
   - Tag `stable` tanpa versi adalah tag lama yang menunjuk v2.41; biarkan
     apa adanya, jangan dipindah atau dihapus.

## Versi

- `X.Y` minor: perubahan perilaku, tampilan, atau perbaikan bug.
- `X.Y.Z` patch: hanya dokumen/typo, tanpa perubahan exe.
- Nomor di GUI, README, tag, dan judul Release harus identik.

## Aturan teknis (jangan diubah tanpa alasan kuat)

- `gui/Dw3FarmGui.cs` dibangun dengan `csc.exe` .NET Framework 4 → **C# 5**:
  tanpa string interpolation, `?.`, `nameof`, atau auto-property initializer.
- UI digambar manual dengan GDI+; jangan menambah dependensi (WebView, Node,
  paket NuGet). Hasil build harus tetap satu `.exe` portable.
- `dw3-farm.ps1` disimpan **UTF-8 dengan BOM** dan versi engine-nya
  (`$BotVersion`) dinaikkan kalau perilaku bot berubah.
- Log runtime hanya boleh masuk `logs\` (sudah di-.gitignore). Jangan commit
  `*.log` atau `dw3-gui.ini`.
- Build lokal selalu: `build-gui.cmd`.

## Struktur

- `dw3-farm.ps1` — engine bot (farm + mancing).
- `gui/Dw3FarmGui.cs` — GUI WinForms, tema Digimon World 3.
- `build-gui.cmd` — build exe + embed ikon dan skrip bot.
- `scripts/release.ps1` — rilis otomatis ke GitHub.
- `docs/RELEASE.md` — panduan rilis lengkap.
- `.github/workflows/release.yml` — rilis otomatis saat tag `v*` di-push.
