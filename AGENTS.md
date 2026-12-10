# Aturan repo dw3-auto-farm

Dokumen ini dibaca otomatis oleh agen AI (OpenCode) dan manusia di PC mana pun.
Tujuannya: setiap update, dari siapa pun dan PC mana pun, berakhir dengan tag
**dan** GitHub Release yang bisa di-download.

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
