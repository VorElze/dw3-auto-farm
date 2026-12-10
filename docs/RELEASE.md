# Panduan rilis dw3-auto-farm

Setiap update yang dipakai orang harus punya **tag** dan **GitHub Release**.
Dengan begitu versi lama tetap bisa di-download dan riwayat pekerjaan terlihat.

- Halaman unduhan: <https://github.com/VorElze/dw3-auto-farm/releases>
- Aturan singkat untuk agen/human: [`AGENTS.md`](../AGENTS.md)

## Aset setiap rilis

| Berkas | Isi | Untuk siapa |
|---|---|---|
| `dw3-farm-gui.exe` | Aplikasi portable satu file (GUI + skrip bot + ikon sudah di dalam) | Pemakai biasa, cukup klik dua kali |
| `dw3-auto-farm-vX.Y.zip` | Snapshot lengkap tag: exe, `dw3-farm.ps1`, launcher `.cmd`, README, ikon, sumber GUI | Yang mau lihat/ubah kode atau jalan tanpa GUI |

Tidak perlu install apa pun: Windows 10/11 64-bit sudah punya PowerShell dan
.NET Framework 4. `logs\` dan `dw3-gui.ini` dibuat sendiri saat pertama jalan.

## Rilis versi baru (cara normal)

```powershell
# 1. naikkan versi dulu
#    - gui/Dw3FarmGui.cs  : label "GUI vX.Y"
#    - README.md          : baris baru di tabel riwayat versi
#    - README.txt         : ringkasan singkat
# 2. satu perintah untuk build + commit + tag + push + release
.\scripts\release.ps1 -Version 2.6 -Message "ringkasan perubahan"
```

Skrip akan berhenti kalau label versi atau baris changelog belum ada, jadi tidak
mungkin rilis dengan nomor yang tidak cocok.

Contoh kalau `Message` dikosongkan: commit dan catatan rilis memakai baris
changelog versi tersebut.

## Rilis dari tag lama (membuat ulang aset)

```powershell
.\scripts\release.ps1 -Version 2.4 -Existing
```

Mode `-Existing` tidak membuat commit/tag baru: ia mengambil isi tag `v2.4`,
memaket ulang `dw3-farm-gui.exe` + zip, lalu membuat atau memperbarui release.
Ini yang dipakai untuk mengisi release `v2.4` dan `v2.5` yang sudah telanjur
di-push tanpa release.

## Yang dilakukan skrip

1. Cek repo bersih dan sedang di `main` (mode normal).
2. Cek `GUI vX.Y` di `gui/Dw3FarmGui.cs` dan baris `` | `vX.Y` | `` di `README.md`.
3. `build-gui.cmd` → `dw3-farm-gui.exe`.
4. Commit `vX.Y: <pesan>` (kalau ada perubahan).
5. Tag annotated `vX.Y`, push `main` dan tag ke `origin`.
6. `git archive` tag → `dist\dw3-auto-farm-vX.Y.zip`.
7. Ambil `dw3-farm-gui.exe` dari zip → aset terpisah.
8. `gh release create vX.Y` + catatan (atau `gh release upload --clobber` bila
   release sudah ada), lalu tampilkan URL-nya.

## Rilis otomatis lewat GitHub Actions

`.github/workflows/release.yml` berjalan saat tag `v*` di-push (atau lewat
tombol *Run workflow* di tab Actions dengan input versi). Di runner Windows ia
build exe, membuat zip, lalu membuat release yang sama. Jadi kalau rilis dari
PC lain hanya `git push --tags`, asetnya tetap muncul.

Kalau workflow dan `release.ps1` jalan bersamaan, keduanya idempotent:
release yang sudah ada hanya ditambah asetnya (`--clobber`), catatan diperbarui.

## Verifikasi

```powershell
git ls-remote --tags origin
gh release list
gh release view v2.5 --json url,assets,publishedAt
```

Yang harus terlihat: tag `vX.Y` ada di remote, release berstatus *Latest* untuk
versi terbaru, dan dua aset terdaftar dengan ukuran wajar (±130–140 KB untuk
exe, ±40–50 KB untuk zip).

## Kalau ada yang salah

- **Release terlanjur dibuat dengan aset keliru**: jalankan
  `.\scripts\release.ps1 -Version X.Y -Existing` — aset diunggah ulang.
- **Lupa naikkan versi**: jangan pindahkan tag; buat versi baru.
- **Tag sudah ada tapi belum di-push**: `git push origin vX.Y`.
- **`gh` belum login di PC lain**: `gh auth login` (scope `repo` cukup).

## Riwayat

| Versi | Isi |
|---|---|
| `v2.4` | GUI bertema Digimon World 3, ikon taskbar sendiri, log pindah ke `logs\` |
| `v2.5` | HENTIKAN BOT melepas semua tombol → karakter langsung berhenti |
| `v2.6` | Layar MENANG!/level-up langsung ditutup (dulu bot tertahan puluhan detik karena hanya tombol X yang tertekan) |
