# Catatan v2.13 — 11 Desember 2026

Dokumen ini mencatat apa yang diubah, angka yang dipakai sebagai bukti, dan
batasan yang masih tersisa. Tujuannya supaya perbaikan ini tidak "hilang" saat
kode berubah lagi.

## 1. Akar masalah: kotak chat mencuri tombol

Kotak chat di kanan bawah bisa memegang fokus keyboard. Selama fokus itu, setiap
tombol yang diposting bot masuk ke dalam kotak, bukan ke game.

Diukur langsung di klien asli (1025x672, ambang `40*sx*sx` = 25 px):

| Keadaan | `ChatTyped` |
|---|---|
| kotak kosong, tidak fokus | 0 |
| setelah Enter (kosong, ada caret) | 39 |
| kotak berisi teks `adwsadwsadws…` | 304–316 |

Enter yang membuka fokus itu. Z dan `2` **tidak** keluar dari kotak, hanya Esc.

Perbaikan:

- urutan konfirmasi sekarang **Z → 2 → Enter**, lalu **Esc** kalau kotak terisi;
- loop utama mengirim **Esc lebih dulu** sebelum tombol lain,
  baris log: `chat_lock,<hp>,<ds>,-,chat entry focused (bright=N) -> Esc`.

## 2. Timer macet memakai HP|DS saja

Kunci timer dulu `HP|DS|lebar label`. Lebar label berubah sendiri di layar yang
sama (122, 112, 101, 132 dalam 7 detik), jadi timer ter-reset terus dan tangga
macet tidak pernah jalan. Sekarang `$key = "$hp|$ds"`; label yang berubah tidak
lagi memalsukan "ada kemajuan".

## 3. Giliran sah = label ≥ 20 px **dan** bingkai emas bar perintah

- Label aksi minimal 20 ref-px. Field hanya 5 px.
- Lantai pucat map Mushroom tetap lolos uji warna dan sempat terbaca sebagai
  "label 49–110 px": 86 battle palsu dalam 95 detik, masing-masing membuang satu
  V-Breath ke field kosong.
- Bingkai emas bar perintah memisahkan keduanya. Terukur: **130–253 px saat
  giliran nyata** (dw3-live2, dw3-live3, frame samples2), **0 px di 20 frame
  field**.
- Pengecualian dialog bisu dipertahankan: label 1–3 px hanya dianggap giliran
  kalau `$inBattle` sudah true.

## 4. Tangga macet 20 / 40 / 60 / 80 detik

Tiap rung tidak lagi me-reset penghitungnya sendiri. Bukti sandbox `-GreyAll`
(semua tombol ditelan): `stuck_flush` 21 s → `stuck_tukar` 41 s →
`stuck_kabur` 60 s → `stuck_panel` 81 s, dan tiap Enter dari tangga langsung
ditutup Esc (`chat_lock`) sehingga tidak menumpuk.

## 5. Battle dari mancing memakai jalur yang sama

Tidak ada kode battle terpisah untuk mode mancing. Blok mancing hanya mengurus
cast dan reel (Space), lalu `continue`. Begitu frame punya giliran sah
(`$turnReady`), loop masuk ke cabang `--- battle turn ---` yang sama dengan farm:
ladder skill, `skill_shift`, `skill_reprobe`, tangga macet, dan `Confirm`.

Bukti kode:

- `dw3-farm.ps1` L1014 `# --- battle turn ---` — satu-satunya tempat memilih dan
  menekan X/Right/Z/2/Enter untuk menyerang.
- L745 `if ($Fish -and $map -ge 300)` — blok mancing hanya FishBar/FishScan.
- L918, 948, 971, 984 — hanya Space (cast/reel).

Bukti uji (`-Fish -FishEntry`: field dulu, lalu battle seperti hasil cast):

```
11:22:21,chat_lock,20,59,-,chat entry focused (bright=672) -> Esc
11:22:23,fish_cast,20,59,-,bubble=0 blind retry
11:22:25,battle_start,77,59,61,settled
11:22:25,VBreath,77,59,3,hp2=76 ds2=51
11:22:35,VBreath,72,23,3,hp2=71 ds2=15
11:22:40,HammerPunch,71,15,2,hp2=71 ds2=9
11:22:44,basic,70,5,1,hp2=69 ds2=5
```

Urutannya sama persis dengan farm: VBreath sampai DS 15 %, HammerPunch sampai
DS 5 %, lalu basic karena 5 % < 7 % (harga slot 2).

## Batasan yang masih ada (belum diperbaiki)

1. **Header peta kadang terbaca 49 di field.** `MapHeader` mengukur teks putih
   di sudut kanan atas; di sebagian keadaan peta angkanya jatuh ke puluhan.
   Akibatnya frame field masuk cabang panel, dan `WinTitle >= 200` membaca lantai
   pucat sebagai "MENANG" sehingga Z ditekan berulang. Di `farm-105820.log` ada
   261 `panel_advance` dalam 18 menit. Tidak membekukan bot, tetapi membuang
   waktu dan menekan Z di field.
2. **Slot 2 jarang terpakai saat DS rendah.** Di log 18 menit: 17 VBreath,
   0 HammerPunch, 30 basic. Itu sesuai aturan (slot 2 butuh 7 % DS, sering cuma
   tersisa 3 %), bukan bug — tapi artinya "coba 2x lalu geser ke kiri" baru
   terlihat saat DS di atas 7 %.
3. **Sandbox tidak memodelkan bar mancing.** `-Fish` hanya menguji jalur battle
   setelah cast; FishBar/FishScan tetap diuji terpisah oleh `-Probe` pada
   tangkapan layar asli.

## Cara mengukur ulang

```powershell
# sandbox: field -> battle dalam mode mancing
powershell -NoProfile -File "$env:TEMP\opencode\dw3-sandbox-battle.ps1" `
  -Seconds 28 -Title DWSFISH2 -Fish -FishEntry -FieldSeconds 5 -ChatTrap

# ukur satu tangkapan layar (bar, peta, label, emas)
powershell -NoProfile -File .\dw3-farm.ps1 -Probe "C:\path\frame.png"
```
