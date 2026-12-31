param(
  # 0 or less = run until the window is closed or Ctrl+C, no deadline.
  [int]$Seconds = 600,
  [string]$LogPath = (Join-Path ([System.IO.Path]::GetTempPath()) "farm.log"),
  [string]$Probe = "",
  [int]$ForceW = 0,
  [int]$ForceH = 0,
  [double]$HealBelow = 100,
  [double]$SaveDsBelow = 45,
  [switch]$Fish,
  # Farming 3Lure: farm A-D as usual and keep Triple Lure (1h) from the bag
  # active only while the top-centre duration timer is not showing.
  [switch]$Lure,
  # Oasis: fish Mobius Desert lake, keep Repel on, walk back when casts run
  # out, and always flee Plesiomon.
  [switch]$Oasis,
  [int]$FishBubble = 800,
  [double]$FleeBelow = 30,
  # Length of one field walk tap in ms. Short taps plus alternating opposite
  # keys keep the character within ~1 step of where the bot started.
  [int]$StepMs = 150,
  # Partner skills, strongest first, as slot numbers counted from the left:
  # "3,2" opens slot 3 (V-Breath) and falls back to slot 2 (Hammer Punch).
  [string]$SkillSlots = "3,2",
  # Dead turns a skill slot may cost before the ladder drops one rung to the left.
  [int]$SkillTries = 2,
  # Trade mode: press the Right arrow in the game market (tab Jual) N times.
  # One press adds one item through the "Banyak" stepper, same as its + button.
  # 0 = normal farm/fishing bot. Clamped to 1..1000.
  [int]$Trade = 0
)
$ErrorActionPreference = "Stop"
if ($Oasis) { $Fish = $true }
# Bumped every time the shipped behaviour changes, so a log or a console banner
# tells you which file is actually running. v1 = farm only, v2 = + fishing and
# the flee-below-30% rule, v2.1 = -Seconds 0 (unlimited) and dark frames are no
# longer mistaken for a minimized window, v2.2 = short alternating field taps so
# the character jitters in place instead of walking into a portal, v2.3 = the log
# folder is created on demand so callers can point -LogPath into logs\, v2.6 =
# panel keys advance on a step counter, so the MENANG! screen is dismissed
# instead of being stuck on a never-repeating signature, v2.7 = the fishing bar
# is detected by its blue frame + lavender dead blocks + green zones, so the
# bot reels only when the cursor really sits in a green zone and battles are no
# longer mistaken for a bar, v2.8 = the bar is found anywhere on screen (it
# follows the character, not the centre of the window) and the cast is
# retried blind when the hook icon stays hidden, v2.9 = bars are measured as
# the longest widget cluster (stray blue UI no longer hides them) and the
# cursor may stop on a green, grey or yellow zone, not only green.
# v2.12 = the confirm key that ends a battle dialog is Enter/'2', not only Z, so
# a silenced partner no longer freezes the fight (the game shows its hint row,
# the plate collapses to 1-3 px, and every Z was simply ignored for minutes);
# the partner walks a skill ladder from the strongest slot down instead of
# latching on the basic attack, and re-probes the top slot after 8 basics so a
# status that wears off is picked up again.
# v2.13 = the chat entry at the bottom right can hold keyboard focus, and while
# it does it types every posted key into itself instead of the game (measured on
# the live client: "adwsadwsadws..." in the box while the character stood still
# and HP/DS never moved again). Enter is what focuses it when no dialog is up,
# so the key ladder now posts '2' before Enter, closes the box right after
# Enter, and the main loop Escapes a focused box before sending anything else.
# The freeze clock also keys on HP/DS alone: the plate width jitters on one
# unchanged screen, and that jitter reset the timer so the 20 s rung never ran.
# v2.14 = a turn needs the gold frame of the command bar, not just a bright run
# in the label band (the pale Mushroom floor read as a 49-110 px label and the
# bot spent V-Breath on an empty field 86 times in 95 s), and the MENANG fast
# path now requires an unreadable HP bar: the result panel covers the party HUD,
# while battle animations and pale scenery that clear the white-glyph threshold
# still show HP and have nothing to advance.
# v2.15 = the heal actually heals. The "PAKAI KE SIAPA?" gate measured a fixed
# 110x27 box and demanded 250 white px; it only clipped the dialog's top edge, so
# a real dialog read 111 px on a 955x693 client and every heal was cancelled
# after the item was picked and the partner list was shown, before the "pakai"
# key was ever sent. The gate is gone: press Z, close the bag, read HP, and retry
# once with Enter (the game's hint row says "2/Enter pakai") only if HP did not
# move. CloseBag also cycles Esc now, the key the bag itself offers.
# v2.17 = v2.16 is withdrawn: its battle patch was a net loss, so the engine is
# the v2.15 one again, byte for byte, plus two fixes found in the log that
# started this (farm-142116 and the live rerun). Both are old code, not v2.16:
#  1. the "wide plate" gate called any label band wider than 130 ref-px a result
#     panel and answered Z + "not a battle", so a live turn whose band carried
#     the highlighted command's own long name (measured 163 px, "Shining V Force
#     199 DS") looped battle_start -> panel_advance -> battle_start for 19 turns
#     with hp=51 % readable and never sent an attack. A real panel always has an
#     unreadable HP bar, so that is now the second condition.
#  2. the chat-entry gate fired at 40*sx^2 = 21 px, and the chat box's own
#     caption measures 28 px with the box idle, so every pass sent Esc. Esc in
#     this client opens the MENU, so the bot spent a minute opening the game menu
#     over a live battle (13x "bright=28", unknown_screens=48, 0 attacks). The
#     threshold is 60*sx^2: a focused empty entry measures 34-39, typed 304.
# v2.18 = the three battle requests of v2.16 are back, this time without the
# freeze that made v2.16 useless. The freeze was never the battle patch: it was
# the wide-plate gate from v2.11 (fixed in v2.17 above). So v2.18 is v2.17, which
# already attacks on a long-label turn and no longer opens the menu from the chat
# gate, plus:
#  1. "only basic attacks at full DS": a skill was declared dead from ONE DS read
#     750 ms after the press, before its cost was drawn, and two of those dropped
#     the ladder to the basic attack for the rest of the fight. Now a skill read
#     gets a second look ~1 s later, and the DS floors are a 5 % floor instead of
#     the exact V-Breath cost (17 %), which by itself skipped affordable skills
#     such as "Shining V Force 199 DS" on a 1600 pool (12 %). The top rung is
#     re-probed after 3 basics with the wait doubling to 24 when a probe proves
#     nothing, and the per-slot cost is learned from the first real cast.
#  2. "swapping partner devolved the digimon": the 40 s frozen rung sent X, four
#     Rights, Z and confirm, which on the live client did not swap partners, it
#     devolved the active one, and a devolved moveset is why every later turn was
#     a basic attack. That rung is gone: 40 s frozen now flees.
#  3. fishing battles: they enter the same "--- battle turn ---" block, so both
#     fixes apply there too (sandbox -Fish uses the same ladder).
# v2.19 = the freeze ladder no longer runs out. v2.18 escalated at 20/40/80 s and
# then stopped, so every later pass fell straight through to the attack: log
# farm-152029 has 3820 "basic" rows between 17:15 and 18:31 with hp=29 ds=4 never
# changing, and the user's screenshot caught the command cursor parked on
# "Tukar" - each X cancelled the swap list the previous Z had opened, so no turn
# ever resolved and 76 minutes of that run were thrown away. Now one rung per
# 20 s, unbounded, and each rung past the panel cycle presses a key set the
# previous one did not: Left walks a parked cursor back toward slot 1, Enter and
# 2 answer the hint row ("Panah pilih 2/Enter konfirmasi"), Right moves it
# forward. Past the Kabur rung the attack ladder is skipped outright, and every
# 180 s the frame is thrown away and re-settled exactly like a fresh start - the
# recovery that freed this screen on the live client. Sandbox -GreyAll (a frame
# that swallows every key): 45 basics in 130 s before, 9 before the 40 s rung and
# zero after, with stuck_flush -> stuck_kabur -> stuck_panel -> stuck_cycle ->
# stuck_reset in the log.
# v2.20 = a battle whose highlighted label reads 0 px is no longer walked on.
# Live farm-190320 stood still from 19:17:07 to 19:24:11 (7 minutes, zero log
# rows) on a finished battle: map=955..1007 (the header bleeds through the
# battle HUD), plate=0, gold=134, hp=90 ds=5. "Header = field" classified it as
# the field, so the walker pressed W/A/S/D on a battle screen and the turn was
# never resolved. v2.20 answered that with "gold frame + readable party HUD =
# battle", which was wrong: the party HUD is drawn on the field too, and
# GuSlinger 1F's pale floor plus glowing rings read bar=3020 gold=90/72 there.
# The bot then fought the empty map (farm-195425: 33 basic rows, hp=97 ds=67
# frozen). v2.21 takes the command bar's border as one long gold run on a single
# band row (BarGoldLine): 112..196 px on the wedged battle frames, <=12 px on
# every field row of the same map. Sandbox -PaleField is that live field,
# -NoPlate the battle with an unreadable label.
# The panel path also escalates now: it used to press X/Z/X/I with no ladder of
# its own, so farm-190320 climbed to "Z step 382" (246 panel_advance rows,
# hp=11 ds=5 unchanged from 19:26 to 19:35) on a screen whose hint row read
# "Panah pilih 2/Enter konfirmasi". An open fight (a gold-frame row, or a 1..3 px
# label while $inBattle) that has not changed hp|ds for 20 s is handed to the
# same unbounded ladder, and the confirm ladder stops climbing at 20 s so the
# rungs (Left/Enter/2/Right, Esc cycle, 180 s re-settle) take over.
# v2.22 = DS akhirnya terbaca. HpDs mengambil dua frame emas pertama di kolom
# kiri dan menyebutnya HP lalu DS. Saat DS hampir habis barnya hanya menggambar
# 1 px, aturan lama menuntut 2 px, jadi bar EXP di bawahnya yang dilaporkan
# sebagai DS. Live 21:00 layar menampilkan HP 5108/5418 DS 4/525 EXP ~69%, engine
# membaca 91/69; akibatnya `$ds -ge $need` selalu benar dan giliran dihabiskan
# untuk cast skill tanpa DS (baris skill_shift, basic). Sekarang bar EXP dikenali
# dari isinya yang oranye dan DS kosong boleh 1 px: frame yang sama terbaca 91/1,
# dan battle live 21:02 (HP 25784/27349 DS 9/1295) terbaca 92/1.
# v2.25 = HP akhirnya terbaca. Isi bar HP berwarna kuning (255,216,74) dan ikut
# lolos uji "oranye" v2.22 (R>=200 dan B<=80), jadi frame HP dibuang dan frame DS
# yang dipakai sebagai HP: live 08:08 pada klien 919x740 terbaca hp=66 ds=-1
# padahal layar menampilkan HP 1401/5816 (24%) dan DS 364/829. Bot karena itu
# menyerang di HP 24% dan tidak pernah meminum Power Charge. Sekarang uji oranye
# menuntut G<=190 juga (EXP 255,156,28; HP 255,216,74): frame yang sama terbaca
# 23/66, dan heal langsung jalan (live 08:11: 23 -> 41 -> 59).
# v2.26 = Enter dilarang total. Klien terbaru menampilkan hint "Z/Enter", dan
# v2.24 mengirim Enter sebagai konfirmasi giliran; di klien ini Enter membuka
# kotak free chat, kotak itu memegang fokus keyboard, lalu semua tombol bot
# masuk ke dalam kotak dan giliran menggantung. Sekarang SEMUA konfirmasi
# (giliran, dialog status, pakai item, siklus macet) memakai Z (VK 0x5A, scan
# 0x2C); tidak ada satu pun 0x0D yang dikirim ke game. Aturan ini juga ditulis
# di AGENTS.md dan dijaga scripts/check-keys.ps1, yang dipanggil build-gui.cmd.
# v2.27 = lapangan bergaris emas tidak lagi diserang. Pagar emas Shell Beach
# masuk ke band command bar dan terbaca satu run 71..204 px (live 10:47,
# hp=97 ds=1), jadi bot mengira sedang battle dan menghabiskan menit-menit
# menekan basic tanpa musuh: tidak pernah ada MENANG dan HP/DS beku. Kerangka
# emas sekarang wajib disertai plakat gelap di bawahnya (BarPlaque; bar asli
# 29-40 %, lapangan 10-15 %), jadi lapangan kembali dilewati walker. Jam beku
# juga tidak lagi hanya memantau HP/DS: basic attack tidak mengubah keduanya,
# jadi battle sehat terbaca beku, bot lari di detik ke-40 dan tidak pernah
# MENANG (live 10:41: 33 basic hp=97 ds=1, tanpa MENANG). Sekarang isi bar HP
# musuh ikut dihitung (EnemyHp; live 1548 -> 1032 -> 516 -> 0 saat tiap musuh
# mati), jadi setiap pukulan yang mendarat mereset jam beku. Konfirmasi
# giliran tetap Z (diuji live: '2' tidak menutup perintah Run, Z berikutnya
# mengakhiri battle); Enter tetap dilarang karena membuka free chat. Uji hint
# row dihapus dari $turnReady (dialog bisu sudah tertangkap inBattle + plate
# 1..3) dan panel MENANG mereset $inBattle.
# v2.28 = kerangka emas + plakat gelap masih bisa dipalsukan tebing Shell Beach.
# Run GUI live 13:32 berdiri di lapangan dekat tebing dan mencatat 30 basic
# dengan e=14, gold=115, plaque>=22 (tebing di belakang pagar membuat band
# gelap). Giliran sekarang juga wajib membawa HUD musuh (EnemyHud: baris dengan
# run panel maroon 42,8,16 sepanjang 70+ px; lapangan 0-1 baris, battle asli
# 5-69 baris, terukur live 12 Des 2026 di 1121x691).
# v2.30 = battle Snow Mountain ber-command bar biru ("Run") tidak lagi dilewatkan.
# Bingkai emas terbaca 24/2 (goldOk false, plaque 21) walau HUD musuh 41-46 baris,
# jadi giliran sekarang juga diterima lewat baris hint "Arrows choose 2/Enter
# confirm" (216-313 px) - tetapi HANYA dengan HUD musuh >=20 baris. Gerbang itu
# wajib: frame lapangan mengukur hint 121-645 px dengan 0-5 baris HUD musuh, dan
# draf tanpa gerbang menyerang peta 3 menit (battle_start e=4, DS tidak turun).
# v2.31 = flee yang GAGAL tidak lagi dianggap final. GuSlinger live 10:06:00
# menampilkan "Seraphimon gagal kabur!" pada hp=13; flag $fledThisBattle dulu
# menahan semua percobaan berikutnya, jadi bot menyerang di hp=2 sampai digimon
# mati (10:06:09 hp 2 -> 97 = swap, Bearmon 0/4212 di panel MENANG). Sekarang
# flag di-arm ulang tiap turn selama HP masih < 30% (cooldown 3 s, maks 4 kali).
# Panel MENANG di map ini juga terukur win=433 dengan invPct=44, jadi gerbang
# "invPct < 15" memblokir jalur cepat (0 baris MENANG di GuSlinger/Central Park).
# Ambang win sekarang diskalakan (450 * sx^2), di atas tas (213 -> 324) dan di
# bawah panel hasil (433..524). Dua wedge ikut ditutup: rung 60 s menekan Left
# lalu Z (skill yang tersangkut di target-mode tidak pernah kembali ke "Serang"
# karena X hanya membatalkan prompt), dan heal membaca HP sekali lagi sebelum
# membuka tas supaya potion tidak terbuang di frame transisi (heal_noop 41->41).
# v2.32 = party tidak lagi mati diam-diam di Snow Mountain. Live 14:02-14:25
# mencatat dua digimon hilang (19 -> 97 pada 14:21:31, 16 -> 97 pada 14:24:28)
# padahal 16% sudah terbaca sejak 14:23:44: flee menuntut $hpLowRuns -ge 2, jadi
# dua giliran dihabiskan untuk menunggu bacaan kedua dan digimon mati sebelum
# Kabur. Sekarang HP di bawah 20% langsung Kabur pada bacaan pertama (bacaan
# tunggal masih ditolak di 20-30% supaya bar yang berkedip tidak membuang
# giliran). Heal juga berhenti mengklaim sukses: lompatan HP 40 poin tanpa heal
# dicatat sebagai `swap`, dan satu heal_noop mematikan heal untuk sisa run
# (14:23:44 membakar dua Super Charge - tas masih 110 - untuk lead 16% yang
# tetap 16%, lalu mati).
# v2.33 = satu frame salah baca tidak lagi memutuskan apa pun. Di Central Park
# 15:29:29 bar dibaca hp=41 padahal HUD mencetak "HP 3064/3292" (93%), dan
# glitch sekelas itu membeli potion di party penuh (baris heal 50 -> 76, 51 ->
# 76) sekaligus memalsukan kematian sebagai `swap` (window 6 bacaan cukup satu
# nilai rendah). Sekarang heal butuh DUA capture segar 400 ms terpisah yang
# sama-sama di bawah ambang, `swap` butuh minimal dua bacaan rendah di window,
# dan Kabur kembali menuntut dua bacaan rendah - jalur "HP <20% langsung Kabur"
# dibuang karena satu frame glitch bisa membuat bot kabur dari battle sehat.
# Heal juga berhenti membayar dua kali: percobaan kedua dihapus, verifikasi
# sesudah minum dibaca 6x selama 4 detik, dan noop hanya menjeda heal 5 menit
# (bukan mematikannya untuk sisa run). Tas membuktikan biayanya: Super Charge
# 110 -> 90 dalam satu jam uji.
# v2.40 = partner yang kena Bisu/silence tidak lagi memutar tangga skill
# sampai macet. Bar aksi menggambar slot skill 2-3 gelap (rata-rata 46-54,
# 97-99 % piksel gelap) sementara slot 1 basic tetap terang; detektor baru
# SkillDim membaca dua slot itu dan memaksa basic attack saja, tanpa retry,
# skill_shift, re-probe, atau Tukar/devolve, lalu skill kembali normal begitu
# ikon menyala lagi. Frame yang benar-benar gelap (Bright < 12) setelah 2,4 dtk
# juga mengirim basic X+Z alih-alih hanya menunggu. Berlaku di battle farm dan
# v2.41 = kursor bar aksi kini dibaca dari bingkai sorot cyan/putih (BarSel)
# lalu digeser per langkah ke slot tujuan (MoveBarTo), bukan reset X atau
# hitungan Right. Saat DS habis / skill ditolak, kursor hanya bergeser ke KIRI
# melewati skill (slot 3 -> 2 -> 1 serangan biasa); Left tidak pernah dikirim
# dari slot 1 sehingga tidak membungkus ke Tukar/devolve/Kabur. Geometri bar
# memakai toleransi tan ketat (14) agar latar gurun tidak dikira bar, dan
# rung macet 60 dtk memilih slot 1 secara visual. Berlaku di battle farm dan
# -Fish karena keduanya memakai loop battle yang sama.
# v2.42 = mode Farming 3Lure (-Lure): farm A-D seperti biasa, ditambah pemakaian
# Triple Lure (1h) dari inventory HANYA saat teks durasi di atas-tengah layar
# tidak aktif (warna cyan 79,180,255 di lapangan; versi redup 33,75,114 di
# belakang tas ikut dicek sebelum Z). Bot memindai grid tas 10x6 untuk ikon
# Triple Lure, menggeser kursor ke slot itu, lalu mencocokkan judul dan lima
# baris keterangan di panel kanan sebelum menekan Z - posisi item boleh
# berubah. Gagal/belum ketemu tidak diulang cepat (jeda 60 dtk / 5 mnt), dan
# selama timer aktif tas tidak dibuka sama sekali. -Lure diabaikan bila -Fish.
# v2.43 = perbaikan 3Lure tidak memakai item: jendela berlebar ganjil membuat
# grid/panel tas bergeser 1 px dari rumus DX sehingga ikon di posisi mana pun
# hanya cocok 223/422 piksel (ambang 60%) dan panel kanan meleset. Offset tas
# kini memakai pembulatan floor (DXB) dan pencocokan ikon/panel mencoba
# pergeseran 1 px di keempat arah. Saat transisi encounter mengabaikan tombol I,
# percobaan ulang dipercepat 5 dtk, bukan menunggu 60 dtk.
# v2.44 = mode Trade (-Trade N): bot mengirim tombol panah kanan (VK 0x27, scan
# 0x4D, extended) ke jendela DW3 Online sebanyak N kali (1..1000, jeda 60 ms di
# luar hold 45 ms Key). Di pasar tab Jual satu tekan panah kanan = satu item
# lewat stepper "Banyak", sama dengan tombol +; tidak ada klik mouse, Z, Enter,
# maupun screenshot. Menu TRADE di GUI memberi pilihan +1/+5/+10/+50/+100/+1000
# lalu Enter/OK menjalankan sesi ini; log trade-*.log mencatat tiap 25 tekan.
# v2.46 = prioritas target battle: saat ada lebih dari satu musuh, bot membaca
# hint di atas tombol Attack/skill (merah "Disadvantage" = 1, hijau "Advantage"
# = 2). Selama merah, bot menekan Down (VK 0x28, scan 0x50, extended) untuk
# memutar target sampai hijau, maksimal (jumlah musuh - 1) percobaan, lalu
# menyerang seperti biasa. Jumlah musuh dihitung dari bingkai emas HUD kanan atas.
$BotVersion = "2.46"
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Runtime.InteropServices; using System.Drawing;
public class F17 {
  public delegate bool EnumProc(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  [DllImport("user32.dll")] public static extern IntPtr GetWindowDC(IntPtr h);
  [DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr h, IntPtr dc);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("gdi32.dll")] public static extern bool BitBlt(IntPtr d,int x,int y,int w,int h,IntPtr s,int sx,int sy,int rop);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }

  // Reference layout was calibrated on a 1300 px wide window. The interface
  // scales with width only (height does not move the HUD), so every horizontal
  // and vertical offset below is expressed in 1300-width units and multiplied
  // by Sx().
  const int REF_W = 1300;
  const int REF_CB = 807;
  const int REF_CY = 419;

  public static int CB = 0;
  // scratch buffers reused by FishScan so the per-frame hook scan does not
  // allocate a full-frame mask on every call
  static bool[] mask; static int maskW, maskH;
  static readonly System.Collections.Generic.Stack<int> stack = new System.Collections.Generic.Stack<int>();
  public static double Sx(Bitmap b) { return b.Width / (double)REF_W; }

  public static IntPtr Find(string t0) {
    IntPtr f=IntPtr.Zero;
    EnumWindows((h,p)=>{ var t=new StringBuilder(256); GetWindowText(h,t,256);
      if (t.ToString()==t0 && IsWindowVisible(h)) { f=h; return false; } return true; }, IntPtr.Zero);
    return f;
  }
  public static Bitmap Cap(IntPtr h) {
    try {
      RECT r; GetWindowRect(h, out r);
      int w=r.R-r.L, hh=r.B-r.T;
      if (w<200||hh<200) return null;
      var b=new Bitmap(w,hh);
      using (var g=Graphics.FromImage(b)) { IntPtr dc=g.GetHdc(); PrintWindow(h,dc,2); g.ReleaseHdc(dc); }
      CB = ContentBottom(b);
      return b;
    } catch { return null; }
  }
  public static void Prepare(Bitmap b) { CB = ContentBottom(b); }
  // PrintWindow hands back an all-black frame for this OpenGL window now and
  // then (measured: mean brightness 0 with flags 0, 2, 4 and 8, even after
  // DwmFlush, while the game was drawing normally). BitBlt of the window DC
  // reads real pixels instead, but it is a screen read: if another window covers
  // the game it returns that window. The caller therefore checks the result for
  // game-specific marks (HP bar or map header) before trusting it.
  public static Bitmap CapAlt(IntPtr h) {
    try {
      RECT r; if(!GetWindowRect(h, out r)) return null;
      int w=r.R-r.L, hh=r.B-r.T;
      if (w<200||hh<200) return null;
      var b=new Bitmap(w,hh);
      using (var g=Graphics.FromImage(b)) { IntPtr dc=g.GetHdc(); IntPtr s=GetWindowDC(h);
        BitBlt(dc,0,0,w,hh,s,0,0,unchecked((int)0x40CC0020)); ReleaseDC(h,s); g.ReleaseHdc(dc); }
      CB = ContentBottom(b);
      return b;
    } catch { return null; }
  }
  public static void Key(IntPtr h,int vk,int sc,bool ext) {
    long lp = 1L | ((long)sc<<16);
    if (ext) lp |= (1L<<24);
    PostMessage(h,0x0100,(IntPtr)vk,(IntPtr)lp);
    System.Threading.Thread.Sleep(45);
    PostMessage(h,0x0101,(IntPtr)vk,(IntPtr)(lp|(1L<<30)|(1L<<31)));
  }
  public static void Hold(IntPtr h,int vk,int sc,int ms) {
    long lp = 1L | ((long)sc<<16);
    PostMessage(h,0x0100,(IntPtr)vk,(IntPtr)lp);
    System.Threading.Thread.Sleep(ms);
    PostMessage(h,0x0101,(IntPtr)vk,(IntPtr)(lp|(1L<<30)|(1L<<31)));
  }
  // Keyup only. Key() posts down and up back to back; a window that samples
  // input once per frame can process the down before the up lands and then see
  // the key as still held, which swallows every later command. Re-posting the
  // release with no new press is harmless and clears that state.
  public static void KeyUp(IntPtr h,int vk,int sc) {
    long lp = 1L | ((long)sc<<16) | (1L<<30) | (1L<<31);
    PostMessage(h,0x0101,(IntPtr)vk,(IntPtr)lp);
  }
  static bool In(Bitmap b,int x,int y){ return x>=0&&y>=0&&x<b.Width&&y<b.Height; }

  public static int Bright(Bitmap b) {
    int n=0, sum=0;
    for (int y=0;y<b.Height;y+=16) for (int x=0;x<b.Width;x+=16) {
      Color c=b.GetPixel(x,y); sum += (c.R+c.G+c.B)/3; n++;
    }
    return n==0?0:sum/n;
  }
  // Skill slots of the bottom action bar. A silenced ("Bisu") partner has every
  // skill icon greyed: measured 18 Dec 2026 at 866x637 (Screenshot 103419/103429)
  // and 1025x672 (dw3-live2): mean 31-92, 65-99 % dark pixels and 0-34 % bright,
  // while a normal battle bar reads mean 97-168 and 55-100 % bright. Slot 1
  // (basic fist) stays lit. Slot count varies with the digimon (7 boxes / 2
  // skills, 9 boxes / 4 skills) and the bar is centred, so the boxes, pitch and
  // count are read from the tan frame row instead of hardcoded coordinates.
  // Shared geometry of the bottom action bar: {nSlots, size, pitch, y}.
  // The bar is centred and its boxes carry a tan top border; one box (the
  // highlighted one) has a bright cyan/white border instead, so N-matched<=1.
  static int[] BarGeom(Bitmap b) {
    int W=b.Width, H=b.Height, cb=CB; if (cb<=0) return null;
    int minLen=Math.Max(8,(int)(0.025*cb)), maxLen=(int)(0.085*cb);
    int ya=(int)(0.86*cb), yb=Math.Min(H-1,(int)(0.955*cb));
    int bestY=-1, bestN=0;
    var best=new System.Collections.Generic.List<int[]>();
    for (int y=ya; y<=yb; y++) {
      var runs=new System.Collections.Generic.List<int[]>();
      int s=-1;
      for (int x=0; x<W; x++) {
        Color c=b.GetPixel(x,y);
        // Exact border tan (168,122,96) with a tight tolerance: the loose
        // ±45 window matched the desert ground behind the bar (live 866x637
        // Mobius Desert), so BarGeom found background patches and no slots.
        bool hit=Math.Abs(c.R-168)<=14 && Math.Abs(c.G-122)<=14 && Math.Abs(c.B-96)<=14;
        if (hit) { if (s<0) s=x; }
        else if (s>=0) {
          int len=x-s;
          if (len>=minLen && len<=maxLen) runs.Add(new int[]{s,x-1});
          s=-1;
        }
      }
      if (s>=0) { int len=W-s; if (len>=minLen && len<=maxLen) runs.Add(new int[]{s,W-1}); }
      if (runs.Count>bestN) { bestN=runs.Count; best=runs; bestY=y; }
    }
    if (best.Count<2) return null;
    var lens=new System.Collections.Generic.List<int>();
    foreach (int[] r in best) lens.Add(r[1]-r[0]+1);
    lens.Sort();
    int size=lens[lens.Count/2];
    var use=new System.Collections.Generic.List<int[]>();
    foreach (int[] r in best) if (Math.Abs((r[1]-r[0]+1)-size)<=Math.Max(2,size/5)) use.Add(r);
    if (use.Count<2) return null;
    var starts=new System.Collections.Generic.List<int>();
    var centers=new System.Collections.Generic.List<double>();
    foreach (int[] r in use) { starts.Add(r[0]); centers.Add((r[0]+r[1])/2.0); }
    int pitch=0;
    for (int i=1; i<starts.Count; i++) {
      int d=starts[i]-starts[i-1];
      if (d>=size+1 && (pitch==0 || d<pitch)) pitch=d;
    }
    if (pitch<=0) return null;
    int nSlots=0;
    for (int N=5; N<=11; N++) {
      bool ok=true; int matched=0;
      var seen=new bool[N];
      foreach (double c in centers) {
        int bj=-1; double bd=1e9;
        for (int j=0; j<N; j++) {
          double pc=(W-1)/2.0+(j+1-(N+1)/2.0)*pitch;
          double dd=Math.Abs(pc-c);
          if (dd<bd) { bd=dd; bj=j; }
        }
        if (bd>Math.Max(3,pitch*0.3)) { ok=false; break; }
        if (!seen[bj]) { seen[bj]=true; matched++; }
      }
      if (ok && N-matched<=1) nSlots=N;
    }
    if (nSlots<2 || nSlots<=5) return null;
    return new int[]{nSlots,size,pitch,bestY};
  }
  public static bool SkillDim(Bitmap b) {
    int[] g=BarGeom(b); if (g==null) return false;
    int W=b.Width, nSlots=g[0], size=g[1], pitch=g[2], bestY=g[3];
    int inset=Math.Max(2,size/8);
    for (int slot=2; slot<=nSlots-4; slot++) {
      double cx=(W-1)/2.0+(slot-(nSlots+1)/2.0)*pitch;
      int x0=(int)Math.Round(cx-size/2.0);
      int n=0, bright=0; long sum=0;
      for (int y=bestY+inset; y<bestY+size-inset; y++)
        for (int x=x0+inset; x<x0+size-inset; x++) {
          if (!In(b,x,y)) continue;
          Color c=b.GetPixel(x,y);
          int mx=Math.Max(c.R,Math.Max(c.G,c.B));
          n++; sum += (c.R+c.G+c.B)/3;
          if (mx>140) bright++;
        }
      if (n==0) return false;
      if (bright*100 >= n*45 || sum/n >= 95) return false;
    }
    return true;
  }
  // Highlight border colors of the selected slot (blue/white/cyan frame).
  static bool Hl(Color c) {
    return c.B>=175 && c.G>=150 && c.B>=c.R-12 && c.G>=c.R-8 && c.G+c.B>=360;
  }
  // Highlighted command-bar slot: {selected 1..N or 0, slot count N}.
  // The selected box has a bright cyan/white border drawn around the slot
  // (about 1 px outside the tan box, shifted up ~12 % of its size) while every
  // other box has the tan border (max 168). Score the four sides separately and
  // take the weakest: random blue sky/digimon behind the bar can light one or
  // two sides of a wrong slot, but never all four sides of the same box.
  public static int[] BarSel(Bitmap b) {
    int[] none=new int[]{0,0};
    int[] g=BarGeom(b); if (g==null) return none;
    int W=b.Width, nSlots=g[0], size=g[1], pitch=g[2], boxY=g[3];
    int up=(int)Math.Round(size*0.12);
    int yT=boxY-up, yB=boxY+size-3;
    int best=0, bestScore=0;
    for (int slot=1; slot<=nSlots; slot++) {
      double cx=(W-1)/2.0+(slot-(nSlots+1)/2.0)*pitch;
      int x0=(int)Math.Round(cx-size/2.0);
      int[] tot=new int[4]; int[] hit=new int[4];
      for (int yy=yT-1; yy<=yT+2; yy++)
        for (int xx=x0; xx<x0+size; xx++) {
          if (!In(b,xx,yy)) continue; tot[0]++;
          if (Hl(b.GetPixel(xx,yy))) hit[0]++;
        }
      for (int yy=yB-1; yy<=yB+2; yy++)
        for (int xx=x0; xx<x0+size; xx++) {
          if (!In(b,xx,yy)) continue; tot[1]++;
          if (Hl(b.GetPixel(xx,yy))) hit[1]++;
        }
      for (int xx=x0-2; xx<=x0+1; xx++)
        for (int yy=yT; yy<=yB; yy++) {
          if (!In(b,xx,yy)) continue; tot[2]++;
          if (Hl(b.GetPixel(xx,yy))) hit[2]++;
        }
      for (int xx=x0+size-2; xx<=x0+size+1; xx++)
        for (int yy=yT; yy<=yB; yy++) {
          if (!In(b,xx,yy)) continue; tot[3]++;
          if (Hl(b.GetPixel(xx,yy))) hit[3]++;
        }
      int score=100;
      for (int s=0; s<4; s++) {
        int f = tot[s]==0 ? 0 : hit[s]*100/tot[s];
        if (f<score) score=f;
      }
      if (score>bestScore) { bestScore=score; best=slot; }
    }
    if (bestScore<30) best=0;
    return new int[]{best,nSlots};
  }
  public static int ContentBottom(Bitmap b) {
    for (int y=b.Height-1; y>=0; y--) {
      int n=0;
      for (int x=0; x<b.Width; x+=8) {
        if (!In(b,x,y)) continue;
        Color c=b.GetPixel(x,y);
        if (c.R+c.G+c.B > 60) { n++; if (n>3) return y; }
      }
    }
    return b.Height-1;
  }
  static int White(Bitmap b,int x0,int x1,int y0,int y1) {
    int n=0;
    for (int y=y0;y<=y1;y++) for (int x=x0;x<=x1;x++) {
      if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
      if (c.R>170&&c.G>170&&c.B>170) n++;
    }
    return n;
  }

  // ---- action name plate ----
  // Returns {span in px, span normalised to a 1300-wide window}.
  // The normalised value is the only quantity that may be compared between
  // different window sizes: the font does not scale perfectly linearly, so the
  // raw pixel span drifts by up to 9 % across sizes.
  // The label is drawn white (244,246,255) while the slot is live and tan
  // (203,165,140) while the turn is still settling; both are the same glyphs,
  // so both must count. The gold frame (217,180,92) stays out because its blue
  // channel is 92.
  public static int[] Plate(Bitmap b) {
    int cb=CB, cx=b.Width/2;
    double sx=Sx(b);
    // The bottom bar is laid out against the content height, not the width:
    // the label sits at 0.88 * cb at 1616x939 (821..833) and at 1067x718
    // (620..632), while the icons start at 0.91 * cb. Expressing the band in
    // cb units keeps it above the icons at every size; the old width-based
    // band swallowed the right-arrow glyph and reported 185 instead of 48.
    double sy = cb / (double)REF_CB;
    int y0=cb-(int)(98*sy), y1=cb-(int)(86*sy), hw=(int)(160*sx);
    int mn=99999, mx=-1, tot=0, dark=0;
    for (int y=y0;y<=y1;y++) {
      int rt=0, rd=0, rmn=99999, rmx=-1;
      for (int x=cx-hw;x<=cx+hw;x++) {
        if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
        rt++;
        if (Math.Max(c.R,Math.Max(c.G,c.B)) < 100) rd++;
        if (c.R>=190&&c.G>=150&&c.B>=120) { if(x<rmn)rmn=x; if(x>rmx)rmx=x; }
      }
      tot+=rt; dark+=rd;
      // Glyphs only count on a row that is mostly dark: they are drawn on the
      // command bar, never on pale ground. On the Mushroom map the pale floor
      // and the top edge of the slot row light up rows that are only 37-39 %
      // dark, and they used to read as a 116-153 px "label" - the bot then
      // fought an empty field in a two-second battle_start/panel_advance loop
      // for minutes. Real label rows measure 63-86 % dark.
      if (rt==0 || rd*100 < rt*55) continue;
      if (rmn<mn) mn=rmn;
      if (rmx>mx) mx=rmx;
    }
    int span = mx<0 ? 0 : mx-mn+1;
    // Anything that still fills most of the band is scenery, not a label.
    if (tot>0 && (dark*100 < tot*40 || span*100 > (hw*2)*60)) return new int[]{span, 0};
    int r = span==0 ? 0 : (int)Math.Round(span/sx);
    return new int[]{span, r};
  }

  // Gold frame around the battle command bar. A label alone is not proof of a
  // turn: on the Mushroom map the pale pavement sits in the same band and reads
  // as a 49..110 px "label" with the bar detector also clearing its threshold,
  // so the bot fought an empty field for minutes. The gold frame is drawn only
  // while the command bar is up. Measured live at 1025x672: 130..253 gold pixels
  // with a 120..253 px span on real turns (dw3-live2, dw3-live3, samples2), and
  // exactly 0 on 20 field frames of the same map.
  public static int[] BarGold(Bitmap b) {
    int cb=CB, cx=b.Width/2; double sx=Sx(b), sy=cb/(double)REF_CB;
    int y0=cb-(int)(98*sy), y1=cb-(int)(86*sy), hw=(int)(160*sx);
    int n=0, mn=99999, mx=-1;
    for (int y=y0;y<=y1;y++) for (int x=cx-hw;x<=cx+hw;x++) {
      if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
      if (c.R>=190&&c.G>=140&&c.B<=135&&(c.R-c.B)>=70) {
        n++; if(x<mn)mn=x; if(x>mx)mx=x;
      }
    }
    return new int[]{n, mx<0 ? 0 : mx-mn+1};
  }
  // The gold frame as one long run on a single band row, which is what the
  // command bar's border actually is. BarGold only counts the whole band, and
  // GuSlinger 1F lights that band with scenery: the live field frame measured
  // 3020 white px plus a 90 px "gold" span (glowing floor rings, 5..12 px per
  // row) with no command bar at all, and v2.20 fought the empty map for minutes
  // (farm-195425: 33 basic rows, hp|ds frozen at 97/67). The border row carries
  // 112..196 gold px in one unbroken run (live-now 112, live-216-now 196,
  // dw3-live2 172); every field row stays at 12 or below.
  public static int[] BarGoldLine(Bitmap b) {
    int cb=CB, cx=b.Width/2; double sx=Sx(b), sy=cb/(double)REF_CB;
    int y0=cb-(int)(98*sy), y1=cb-(int)(86*sy), hw=(int)(160*sx);
    int best=0, bestSpan=0;
    for (int y=y0;y<=y1;y++) {
      int n=0, mn=99999, mx=-1;
      for (int x=cx-hw;x<=cx+hw;x++) {
        if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
        if (c.R>=190&&c.G>=140&&c.B<=135&&(c.R-c.B)>=70) { n++; if(x<mn)mn=x; if(x>mx)mx=x; }
      }
      if (n>best) { best=n; bestSpan = mx<0?0:mx-mn+1; }
    }
    return new int[]{best, bestSpan};
  }
  // The command bar sits on a dark plaque. A gold run alone can be scenery: on
  // Shell Beach a real golden fence crosses the bottom of the field and measured
  // 71..204 px in one run inside this very band (live 10:47, hp=97 ds=1, no
  // turn ever resolved because there was no enemy). The plaque just below the
  // frame is what the field cannot fake. Measured in the 26 px band centred on
  // the bar: real command bars 29 % (Attack) and 40 % (Battle Tomahawk), Shell
  // Beach field 10..15 %. Require 22 %.
  public static int BarPlaque(Bitmap b) {
    int cb=CB, cx=b.Width/2; double sx=Sx(b), sy=cb/(double)REF_CB;
    int y0=cb-(int)(84*sy), y1=cb-(int)(58*sy), hw=(int)(130*sx);
    int tot=0, dark=0;
    for (int y=y0;y<=y1;y++) for (int x=cx-hw;x<=cx+hw;x++) {
      if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y); tot++;
      if (Math.Max(c.R,Math.Max(c.G,c.B)) < 100) dark++;
    }
    return tot==0 ? 0 : (dark*100/tot);
  }
  // The enemy HUD itself: a battle always draws at least one dark-red panel
  // (42,8,16) in the top-right list, and the panel colour does not change with
  // HP (the fill does, so a low-HP bar can turn yellow and EnemyHp misses it).
  // Rows with a long run of that colour are the panels; the Shell Beach field
  // only has short dark patches there (max run 46 px live, 51 px on a client
  // shot) because its minimap and scenery never draw a 70+ px maroon band.
  // Measured 12 Dec 2026 at 1121x691: field 0 rows, real battle 5..17 rows.
  // Returns the number of rows that hold such a run.
  public static int EnemyHud(Bitmap b) {
    int x0=b.Width-(int)(260*Sx(b)), y1=(int)(CB*0.40), need=(int)(80*Sx(b));
    int rows=0;
    for (int y=0;y<=y1;y++) {
      int run=0, best=0;
      for (int x=x0;x<b.Width;x++) {
        if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
        if (c.R>=35&&c.R<=50&&c.G<=20&&c.B>=8&&c.B<=30) { run++; if (run>best) best=run; }
        else run=0;
      }
      if (best>=need) rows++;
    }
    return rows;
  }
  // Number of enemy panels drawn in the top-right battle HUD. Each panel has a
  // horizontal gold border on top and bottom; the narrow turn-order sidebar has
  // no 90+ ref-px gold line, so pairs of long gold rows count the enemies.
  // Single fights read 1, the three-enemy screenshots read 3.
  public static int EnemyCount(Bitmap b) {
    int x0=b.Width-(int)(280*Sx(b)), y1=(int)(CB*0.40);
    int need=(int)(90*Sx(b)), gap=Math.Max(2,(int)(5*Sx(b)));
    int lines=0, last=-10000;
    for (int y=0;y<=y1;y++) {
      int run=0, best=0;
      for (int x=x0;x<b.Width;x++) {
        if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
        if (c.R>=190&&c.G>=140&&c.B<=135&&(c.R-c.B)>=70) { run++; if (run>best) best=run; }
        else run=0;
      }
      if (best>=need) {
        if (y-last > gap) lines++;
        last=y;
      }
    }
    return lines/2;
  }
  // Attribute hint above Attack/skill while the partner picks a target:
  // red "Disadvantage: ..." or green "Advantage: ...". Returns 1 for red,
  // 2 for green, 0 when neither text is drawn. The tight colour filters keep
  // the red/green scenery of the battlefield out.
  public static int TargetHint(Bitmap b) {
    int cb=CB, cx=b.Width/2;
    double sx=Sx(b), sy=cb/(double)REF_CB;
    int y0=Math.Max(0,cb-(int)(120*sy)), y1=cb-(int)(102*sy);
    int hw=(int)(280*sx), red=0, green=0, rmn=99999, rmx=-1, gmn=99999, gmx=-1;
    for (int y=y0;y<=y1;y++) for (int x=cx-hw;x<=cx+hw;x++) {
      if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
      if (c.R>=190&&c.R-c.G>=90&&c.R-c.B>=80) { red++; if(x<rmn)rmn=x; if(x>rmx)rmx=x; }
      else if (c.G>=180&&c.G-c.R>=60&&c.G-c.B>=20) { green++; if(x<gmn)gmn=x; if(x>gmx)gmx=x; }
    }
    int need=(int)(100*sx*sx), minSpan=(int)(60*sx);
    if (green>=need && gmx>=0 && (gmx-gmn+1)>=minSpan) return 2;
    if (red>=need && rmx>=0 && (rmx-rmn+1)>=minSpan) return 1;
    return 0;
  }
  // Green fill of the enemy HP bars in the top-right battle HUD (party battles
  // stack up to three panels). A basic attack changes neither the party's HP nor
  // its DS, so the freeze clock ("$hp|$ds") saw a perfectly healthy battle as
  // frozen: live 12 Dec 10:41 logged 33 basic rows at hp=97 ds=1, escalated at
  // 20 s and fled at 40 s, so no fight ever reached MENANG. This is the honest
  // "the turn landed" signal. Measured live on a 3-enemy party battle at
  // 1121x691: 1548 -> 1032 -> 516 -> 0 as each enemy died (each bar is 516 px),
  // and 21 px on the Shell Beach field (minimap green). The fill is (110,230,154)
  // on a (42,8,16) panel, so the strict colour keeps white text (244,246,255)
  // and the tan labels (138,90,52) out.
  public static int EnemyHp(Bitmap b) {
    int x0=b.Width-(int)(250*Sx(b)), y1=(int)(CB*0.40);
    int n=0;
    for (int y=0;y<=y1;y++) for (int x=x0;x<b.Width;x++) {
      if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
      if (c.G>=190&&c.G>=c.R+50&&c.G>=c.B+40) n++;
    }
    return n;
  }
  // White typed text inside the chat entry at the bottom right. While that box
  // holds keyboard focus every posted key is typed into it instead of reaching
  // the game: the live client showed "adwsadws..." in the box (the walker's
  // W/A/S/D) while the character stood still and no battle turn resolved.
  // Esc closes the entry. The idle placeholder "Ketik pesan..." is dim (no
  // pixel reaches 200), so a bright glyph run inside a mostly dark box is the
  // difference between idle and focused-with-text. A solid bright bar (the
  // battle hint row) is rejected by the dark/bright ratio.
  public static int ChatTyped(Bitmap b) {
    int cb=CB;
    double sy = cb / (double)REF_CB;
    int x0=(int)(b.Width*0.78), x1=(int)(b.Width*0.985);
    int y0=cb-(int)(72*sy), y1=cb-(int)(57*sy);
    int bright=0, dark=0, tot=0;
    for (int y=y0;y<=y1;y++) for (int x=x0;x<=x1;x++) {
      if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
      int v=Math.Max(c.R,Math.Max(c.G,c.B));
      tot++;
      if (v<100) dark++;
      if (v>=200 && Math.Abs(c.R-c.G)<30 && Math.Abs(c.G-c.B)<30) bright++;
    }
    if (tot==0 || dark*100 < tot*55) return 0;
    if (bright*100 > tot*35) return 0;
    return bright;
  }
  // Tan glyph pixels of the command-bar label, counted in the same band Plate
  // scans. Plate reports the span of the bright pixels, so two stray pale floor
  // tiles 72 px apart read as a 72 px "label" - on GuSlinger 1F that made the
  // bot fight an empty field for 25 minutes (farm-054236: 483 basic rows, hp 88
  // -> 97, ds 1, a MENU row every 3 s). The label's own glyphs are tan
  // (B <= 160); the pavement is neutral grey, so it contributes almost nothing
  // to this count. Measured: field 11..36 px, real command bar 1016..1717 px at
  // 1616x939, item submenu 315 px.
  public static int TanLabel(Bitmap b) {
    int cb=CB, cx=b.Width/2;
    double sx=Sx(b), sy=cb/(double)REF_CB;
    int y0=cb-(int)(98*sy), y1=cb-(int)(86*sy), hw=(int)(160*sx);
    int n=0;
    for (int y=y0;y<=y1;y++) {
      int rt=0, rd=0, rt2=0;
      for (int x=cx-hw;x<=cx+hw;x++) {
        if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
        rt++;
        if (Math.Max(c.R,Math.Max(c.G,c.B)) < 100) rd++;
        if (c.R>=190&&c.G>=150&&c.B<=160) rt2++;
      }
      if (rt==0 || rd*100 < rt*55) continue;
      n += rt2;
    }
    return n;
  }
  // The hint row "Panah pilih  2/Enter konfirmasi" is drawn at the very bottom
  // only while the game waits for our input, below the action label and the
  // item icons. It exists because TanLabel trusts the label to be tan, and a
  // boss battle does not cooperate: live 07:42 the label ("Panah SIP 40 DS")
  // was drawn WHITE on its plaque at y 612..628 of a 903x701 frame, so TanLabel
  // read 6 px, $turnReady said "field", and the bot jittered W/A/S/D for 34
  // minutes (NO BATTLE for 2068 s) with MetalEteemon's turn sitting open.
  // Measured over 26 frames at ref rows 6..36 above the content bottom, tan
  // glyph pixels: battle awaiting input 238 (903x701), 491/948/2319 (1616x939
  // command bar), attack animation 0, field 0 (live1/2/5, now1/2, c-esc1/2,
  // seq020/033). The ESC/MENU panel also scores 292, but its own detector runs
  // before this one, so the false positive never reaches the attack path.
  public static int HintRow(Bitmap b) {
    int cb=CB, cx=b.Width/2;
    double sx=Sx(b), sy=cb/(double)REF_CB;
    int y0=cb-(int)(36*sy), y1=cb-(int)(6*sy), hw=(int)(b.Width*0.17);
    int n=0;
    for (int y=y0;y<=y1;y++) {
      for (int x=cx-hw;x<=cx+hw;x++) {
        if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
        if (c.R>=190&&c.G>=150&&c.B<=160) n++;
      }
    }
    return n;
  }
  // The ESC/MENU panel ("Lanjutkan / Pengaturan / Kembali ke layar judul /
  // Tutup game") is a centred box over a dimmed world, so the map header still
  // reads as "field" and the walker's arrows would move its cursor - onto
  // "Tutup game". The one thing the world cannot fake is the selected row: a
  // wide flat brown highlight bar. Measured at 955x693 the bar is a 254 px run
  // of (80,46,26) on 7 consecutive rows; the longest brown run on the field is
  // 39 px, on a battle frame 0. Run length is the separator. The bag is the one
  // screen that fakes it: its selected item row measured 320 px (farm-183137
  // 18:43, "Power Charge"), so callers must check InvPct before trusting this.
  public static int MenuPanel(Bitmap b) {
    int W=b.Width, H=b.Height, cb=CB;
    int cy=(31+cb)/2;
    int x0=(int)(W*0.34), x1=(int)(W*0.66);
    int y0=cy-(int)(cb*0.20), y1=cy+(int)(cb*0.20);
    int need=(int)(W*0.20), best=0, rows=0;
    for (int y=y0;y<=y1 && y<H;y++) {
      if (y<0) continue;
      int run=0, bl=0;
      for (int x=x0;x<=x1 && x<W;x++) {
        if (!In(b,x,y)) { run=0; continue; }
        Color c=b.GetPixel(x,y);
        if (c.R>=58&&c.R<=115&&c.G>=28&&c.G<=68&&c.B>=12&&c.B<=48&&(c.R-c.G)>=20) {
          run++; if (run>bl) bl=run;
        } else run=0;
      }
      if (bl>=need) rows++;
      if (bl>best) best=bl;
    }
    return rows>=3 ? best : 0;
  }
  // white text just above the bar: high in battle, absent in the field
  public static int BarWhite(Bitmap b) {
    int cx=b.Width/2, cb=CB; double sx=Sx(b);
    return White(b, cx-(int)(220*sx), cx+(int)(220*sx), cb-(int)(80*sx), cb-(int)(18*sx));
  }
  public static int MapHeader(Bitmap b) { return White(b, b.Width-240, b.Width-5, 42, 62); }

  // ---- centred panels ----
  static int DX(Bitmap b) { return (b.Width-REF_W)/2; }
  // Centred reference offset with floor rounding: an odd window width lands a
  // half pixel off-centre and the client rounds left, so the truncated DX is
  // 1 px right of the real bag grid/text (live 983x788 -> DX=-158, real -159).
  static int DXB(Bitmap b) { return (b.Width - REF_W - 1) / 2; }
  // Title bar is 30 px: the fixed-size bag UI is centred in the client area,
  // measured live as +50/+29 going from an 864x637 to a 964x696 window.
  // Use the bitmap height, not CB: PrintWindow frames leave the 8 bottom
  // border rows black (CB=H-9), which would shift the bag 4 px up and break
  // the exact icon/title/description masks. Verified H=637 -> y 256,
  // H=696 -> y 285 on both PrintWindow and BitBlt frames.
  static int DY(Bitmap b) { return (b.Height + 29) / 2 - REF_CY; }
  public static int InvTitle(Bitmap b) { int dx=DX(b), dy=DY(b); return White(b,360+dx,435+dx,262+dy,292+dy); }
  public static int WinTitle(Bitmap b) { int dx=DX(b), dy=DY(b); return White(b,470+dx,570+dx,262+dy,294+dy); }
  public static int DialogWhite(Bitmap b) { int dx=DX(b), dy=DY(b); return White(b,515+dx,625+dx,355+dy,382+dy); }
  // "PAKAI KE SIAPA?" header band. Absolute ref coords do not survive both
  // client sizes - the list sits 21 ref-px lower at the bot's 1119x763 capture
  // than on a 1103x724 screenshot - so scan a band of rows and keep the widest
  // one. Open list: 116-118 white px in a single row, over 11 consecutive rows.
  // Plain bag: 20. Field: 8.
  public static int HealDialog(Bitmap b) {
    int x0=(int)(0.375*b.Width), x1=(int)(0.480*b.Width);
    int y0=(int)(0.38*b.Height), y1=(int)(0.48*b.Height), max=0;
    for (int y=y0;y<=y1;y++) { int n=0;
      for (int x=x0;x<=x1;x++) { if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
        if (c.R>170&&c.G>170&&c.B>170) n++; }
      if (n>max) max=n;
    }
    return max;
  }
  // Rows of the "PAKAI KE SIAPA?" list. Each digit box on the right prints
  // "cur/max" in green (110,230,154). The font is a fixed pixel font, so two
  // equal numbers render pixel-identical: compare the left glyphs with the
  // right glyphs around the slash instead of OCR-ing digits, and the check
  // survives every window scale because both halves are from the same frame.
  // Returns one long per row, list order: low 2 bits = status (0 full HP,
  // 1 needs heal, 2 unreadable), upper bits = pixel hash of the row (to notice
  // a Z that spent nothing). Empty array = no list visible.
  public static long[] HealState(Bitmap b) {
    int W=b.Width, H=b.Height;
    int x0=(int)(0.50*W), x1=(int)(0.66*W);
    int y0=(int)(0.40*H), y1=(int)(0.60*H);
    if (x1>=W) x1=W-1; if (y1>=H) y1=H-1;
    int nY=y1-y0+1, nX=x1-x0+1;
    bool[][] ink=new bool[nY][]; int[] cnt=new int[nY];
    for (int yy=0; yy<nY; yy++) {
      ink[yy]=new bool[nX];
      for (int xx=0; xx<nX; xx++) {
        Color c=b.GetPixel(x0+xx,y0+yy);
        // The HP numbers print in three colours: green (110,230,154) for a
        // healthy row, yellow (255,216,74) for a damaged one, red (255,100,100)
        // when the row is low (live 18 Dec 09:17: V-mon 892/7286 was red). The
        // highlighted row can be yellow or red too. Missing red dropped that
        // row from the list, shifted every index below it, and left the other
        // damaged digimon unhealed.
        bool g=(c.G>=190 && c.R<=150 && (c.G-c.R)>=70 && c.B>=70)
            || (c.R>=230 && c.G>=190 && c.B>=40 && c.B<=130)
            || (c.R>=230 && c.G>=60 && c.G<=160 && c.B>=60 && c.B<=170);
        ink[yy][xx]=g; if(g) cnt[yy]++;
      }
    }
    var res=new System.Collections.Generic.List<long>();
    int y=0;
    while (y<nY) {
      if (cnt[y]<6) { y++; continue; }
      int ys=y, ye=y;
      while (ye+1<nY && cnt[ye+1]>=2) ye++;
      int hgt=ye-ys+1;
      // hash of the whole band, so a no-op Z is distinguishable from a heal
      ulong hsh=1469598103934665603UL;
      for (int yy=ys; yy<=ye; yy++) for (int xx=0; xx<nX; xx++) {
        hsh ^= ink[yy][xx] ? 1UL : 0UL; hsh *= 1099511628211UL;
      }
      int st=2;
      if (hgt>=5 && hgt<=24) {
        var groups=new System.Collections.Generic.List<int[]>();
        int x=0;
        while (x<nX) {
          bool col=false;
          for (int yy=ys; yy<=ye && !col; yy++) if (ink[yy][x]) col=true;
          if (!col) { x++; continue; }
          int xs=x, xe=x;
          while (xe+1<nX) {
            bool c2=false;
            for (int yy=ys; yy<=ye && !c2; yy++) if (ink[yy][xe+1]) c2=true;
            if (!c2) break; xe++;
          }
          groups.Add(new int[]{xs,xe});
          x=xe+1;
        }
        int n=groups.Count;
        if (n>=3) {
          if ((n&1)==0) st=1;   // different digit counts => cur < max
          else {
            int k=n/2; bool eq=true;
            for (int i=0; i<k && eq; i++) {
              int[] a=groups[i], c=groups[k+1+i];
              if (a[1]-a[0]!=c[1]-c[0]) { eq=false; break; }
              for (int yy=ys; yy<=ye && eq; yy++)
                for (int xx=0; xx<=a[1]-a[0]; xx++)
                  if (ink[yy][a[0]+xx]!=ink[yy][c[0]+xx]) { eq=false; break; }
            }
            st=eq?0:1;
          }
        }
      }
      res.Add((long)((hsh<<2)|(ulong)(long)st));
      y=ye+1;
    }
    return res.ToArray();
  }
  // fraction of dark-maroon panel pixels in the item grid area: the bag is the
  // only screen that fills that rectangle with the panel colour
  public static int InvPct(Bitmap b) {
    int dx=DXB(b), dy=DY(b), n=0, t=0;
    for (int y=400+dy; y<=540+dy; y++) for (int x=400+dx; x<=700+dx; x++) {
      if (!In(b,x,y)) continue; t++;
      Color c=b.GetPixel(x,y);
      if (c.R>=35&&c.R<=115&&c.G<45&&c.B<60) n++;
    }
    return t==0?0:(n*100/t);
  }

  // ---- Farming 3Lure -----------------------------------------------------
  // Live reference pixels at 864x637, stored in the same 1300-wide reference
  // space as InvPct/InvTitle (shifted by dx/dy). Icon: Triple Lure slot at
  // row 4 col 3, 24x24 interior, bottom-right quantity area masked. Title:
  // cyan "Triple Lure (1 h)" text, 149x22. Description: five white lines on
  // the right-hand item panel, 193x65.
  static readonly string LURE_ICON_B64="FwQKFwQKFwQKFwQKFwQKFwQKFwQKFgQJPjweR0cjR0cjR0cjR0cjR0cjR0cjR0cjR0cjR0cjR0cjR0cjR0cjR0cjR0cjR0cjFwQKFwQKFwQKFwQKFwQKFwQKFwQKFgQJPjwed3pmgINlY2MfY2MfY2MfY2MfYmQnWHV/V3eGW3BlY2MfY2MfgINld3pmR0cjFwQKFwQKFwQKFwQKFwQKFwQKFwQKFgQJPjwegINljpBjcHAdcHAdcHAdbnMuanpTZYSBZYSEaH5jcHAdcHAdjpBjgINlR0cjFwQKFwQKFwQKFwQKFgQKFgQJFgQJFQUJQD8fYWEgbm4ebm4ebm4ebm4eaXdMX4ehbXAobm4ebm4ebm4ecHAdcHAdY2MfR0cjFwQKFwQKFwQKFgQKQD0fSUckSEYkSUgkUFAoVFQoVVUoVVUoVVUoVVUoVVYtVFczVVYqVVUoVVUoV1cnbm4ecHAdY2MfR0cjFwQKFwQKFwQKFgQJSUcki494lpl2c3Mkc3Mkc3Mkc3MkcnUtZomUZYudaoN2c3Mkc3Mklpl2i494WFkwlpp+fn8+Y2MfR0cjFwQKFwQKFwQKFgQJSEYklpl2pql0g4Mig4Mig4MigYc2fI9hdZqXdZqbeZN0g4Mig4Mipql0lpl2WFkwlpp+fn8+Y2MfR0cjFgQKFgQKFgQKFgUKS0olcnIlgIAjgIAjgIAjgIAjeotZb569f4MwgIAjgIAjgYEjg4Mig4Mic3MkVVUobm4ecHAdY2MfR0cjVlQqVlQqVlQqV1YrYGAwZGQwZmYwZmYwZmYwZmYwZWc1ZGg8ZWYyZmYwZmYwaGgvgYEjg4Mic3MkVVUobm4ecHAdY2MfR0cjY2MxpqqPs7aNiYksiYksiYksiYksiIs2eqOxeaW7fpyNiYksiYkss7aNpqqPaWo5sLSTk5VJc3MkUVEoNjYeXV0dY2MfR0cjY2Mxs7aNxcmKnJwpnJwpnJwpmaFBlKtzjLe1jLi5ka+KnJwpnJwpxcmKs7aNaWo5sLSTk5VJc3MkTk4oHBweU1MdY2MfR0cjY2MxiYksn58voqM4nZ0rnJwplalph8DimaJGmp86m540nJwpnJwpnJwpiYksZmYwgIAjg4Mic3MkT08oIiIeVVUdY2MfR0cjY2MxiYkst7pp6vDfoqM4nJwpm50vmaJGh8DihsPujbaunJwpnJwpnJwpiYksZmYwgIAjg4Mic3MkVFQoaGgebW0dY2MfR0cjY2MxiYkspqdBt7ppn58vnJwpl6VXjLe0lKt0lKpvY2MxiYksnJwpnJwpnJwpnJwpk61vgcruhoM3lZEoY2MxiYksnJwpm5wrlJk1k5k3ia93ctLtWEo/f3s1Y2MxiYksnJwplJk1OnnDMnbQMXjWL3reLXDRMHPQY2MxiYksgYEpSEowPFJ5OlKAOlKAOlKAOlKAOlKAY2MxiYksdHQpJCQsPz9PQkJSRVFlSm2LSm2LRVFlY2MxiYksd3cpLCwsPj5MQUFRSWmGWLzxWLzxSWmGY2MxiYksmJgpioopLCwsODhGQ0ZXRExgRExgQ0ZXY2MxiYksnJwpmJgvd3d7e3tPfn42fn42fn42fn42Y2MxfX0tiYksiYkyiYl+iYlIiYksiYksiYksiYksY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2Mx";
  static readonly string LURE_TITLE_B64="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIAAABAAAAAAAAAAAAGAAAAAAAx4AADAAA/wAYABgAAMAAAAAABDwAwCAAB/gAwADAAAYAAAAAACBgBgEAAAYABgAGAAAwAAAAAAMDADAMAAAw/DH4MHgBgYb8eAAQGAH4IAABh+GP4YfgDAw35+AAgMAP4QAADDgMc4xzgGBhuHOABAYAc4gAAGGAYwxjDAMDDYMMACAwAwxAAAMMAxhjH+AYGGwf4AEBgBhiAAAYYBjDGMAAwMNgwAAIDADDEAAAwwDHMMYYBgYbBhgAIGAGGQAABhgGPwYZgDAZ2BmAAQMAMMgAADDAMYAweAH+fsB4AAgYAYZAAAAAAAwAAAAAAAAAAAAgAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
  static readonly string LURE_DESC_B64="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJgAAMAABgAAAAAEEAAAAAEBAAAAAAAAAEwAAGAAAwAAAAACCAAAAACAAAAAAAAAACYAADAAAYAAAAABBAAAAABAAAAAAAAAABMcOHgAA8sOLjgB48WHDgB4YaHDgA4cAAmQJkwAAmLBFyAAQTFkyYAQMLkyAAEQAATHHyYAATEHjw4AIJiD58AICFz44AeHAAJgiBMYAJiCRoEAEExBAgAEBC5AEAJAgAEwRAmMAExBI0CACCYggQACAhcgCAEgQADx4cPGAB5w+SPAAxM4OHAAx4uOPAD54AAAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAeCAAgAAAAAAAAGAAAABAAAAAAAAAAAAAJAAAAAAAAAAAADAAAAAgAAAAAAAAAAAAEgAAAAAAAAAAABgAAAAQAAAAAABoceZgCYweMNDjwAAOPDwA4cOPAAAAAAAuCJkgBMYTGFyRMAABEyYAmCNkwAAAAAAXPEzwAmEJhC5MmAAHiZMAfPECYAAAAAALkiYwASCEwhckTGACRMmAIEjZMAAAAAAFyRMcAJBCYQuSJjABImTAECRsmAAAAAAC58mMAHjw88XHExgA+THgBx8cTAAAAAAAAAAGAAAAEAAAAAQAAAAAAAAAAAAAAAAAAAAGAAAAOAAAAAQAAAAAAAAAAAAAAAAAAAADAAAAGAAAAAIAAAAAAAAAAAAAAAAAIABAgYAAAAAAAAAAAgggAHAAAgAAAAAAEAAgQEAAAAAAAAAAAAQQAEgAAQAAAAAACAAQICAAAAAAAAAAAAIIACQAAIAAAAAABYcePBBwAcONDhwAuMPHgAIAOPAAAAAAA0CECBhMAbJFyZAAXGCCYAcABCAAAAAAATPCBAQ+AIEy58cAPBBBMACAHhAAAAAAAJEhAgIQAGyRcgCAGgggmAJACQgAAAAAAEiQgQEIADZIuQBADQQQTAEgBIQAAAAAADh8MGPDgA4cXHHgBI8GJgBwA+GAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMAAAgAACACAAAOAAAAAQAAAAAAAAAAAAGAAAQAADABAAAJAAAAAIAAAAAAAAAAAADAAAIAABgAgAAEgAAAAEAAAAAA48OHAABgcOPDgAQAeAACZ4cAHHgA4AAAkTNkwAAwCICCAAYAJgABMmTAAhAAEAAATJkD4AAYPDhA4AEAEwAAmTPgDwgAeAAAJEzZAYAMEgQgEACACYwASJkABIQAJAAAEiZsgMAGCQIQCABABMYAJEyAAkIAEgAABxMcOGAD588GPADwAmMADiY4AfDAD4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB4YaHAAAAAAAAAAAAAAAAAAAAAAAAAAAAQMLkwAAAAAAAAAAAAAAAAAAAAAAAAAAAICFz4AAAAAAAAAAAAAAAAAAAAAAAAAAAEBC5AYAAAAAAAAAAAAAAAAAAAAAAAAAACAhcgMAAAAAAAAAAAAAAAAAAAAAAAAAAAx4uOGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA";
  static byte[] lureIcon, lureTitle, lureDesc;
  static void NeedLureTpl() {
    if (lureIcon==null) {
      lureIcon=Convert.FromBase64String(LURE_ICON_B64);
      lureTitle=Convert.FromBase64String(LURE_TITLE_B64);
      lureDesc=Convert.FromBase64String(LURE_DESC_B64);
    }
  }
  // Top-centre duration line: exact cyan (79,180,255) on the field, and its
  // dimmed (33,75,114) form behind the inventory overlay. Live active timer
  // counts 261-273 px in this band; idle field frames stay near zero.
  public static int LureTimer(Bitmap b) {
    int W=b.Width, H=b.Height, n=0;
    int x0=(int)(0.32*W), x1=(int)(0.68*W);
    int y0=(int)(0.03*H), y1=(int)(0.12*H);
    for (int y=y0; y<=y1 && y<H; y++) for (int x=x0; x<=x1 && x<W; x++) {
      Color c=b.GetPixel(x,y);
      if (c.R==79 && c.G==180 && c.B==255) n++;
      else if (Math.Abs(c.R-33)<=2 && Math.Abs(c.G-75)<=2 && Math.Abs(c.B-114)<=2) n++;
    }
    return n;
  }
  // Inventory grid is 10 columns x 6 rows, 30 ref-px pitch, 26 px cells with
  // origin (399,342) in 1300-wide reference space.
  static int[] BagCell(int dx,int dy,int r,int c){ return new int[]{399+dx+30*c, 342+dy+30*r}; }
  static bool SelCyan(Color c){ return c.R==79 && c.G==180 && c.B==255; }
  // Index row*10+col of the cyan-outlined selected slot, or -1.
  public static int BagCursor(Bitmap b) {
    int dx=DXB(b), dy=DY(b), best=-1, bestN=0;
    for (int r=0;r<6;r++) for (int c=0;c<10;c++) {
      int[] p=BagCell(dx,dy,r,c); int x=p[0], y=p[1], n=0;
      if (x<0||y<0||x+26>b.Width||y+26>b.Height) continue;
      for (int i=0;i<26;i++) {
        if (SelCyan(b.GetPixel(x+i,y))) n++;
        if (SelCyan(b.GetPixel(x+i,y+25))) n++;
        if (SelCyan(b.GetPixel(x,y+i))) n++;
        if (SelCyan(b.GetPixel(x+25,y+i))) n++;
      }
      if (n>bestN) { bestN=n; best=r*10+c; }
    }
    return bestN>=70 ? best : -1;
  }
  // Locate the Triple Lure icon anywhere in the grid. Bottom-right quantity
  // overlay is masked so a changed stack count never hides the item. The left
  // edge of a cell can sit under the chat/HUD strip (live at 864x637: 4 px =
  // 96 of 422 compared pixels covered), so matching counts close pixels
  // (|dR|+|dG|+|dB| <= 30) and requires 60% of the template to match:
  // selected Triple Lure = 326..422, every other cell <= 62. The right-panel
  // title+description match is still required before Z is pressed.
  // Returns {row,col,closeCount}; row=-1 when no cell matches.
  public static int[] FindLure(Bitmap b) {
    NeedLureTpl();
    int dx=DXB(b), dy=DY(b), bestR=-1, bestC=-1, bestG=-1, bestN=1;
    for (int r=0;r<6;r++) for (int c=0;c<10;c++) {
      int[] p=BagCell(dx,dy,r,c); int good=0, n=0;
      // The bag is centred with floor rounding, so a 1 px difference between
      // window widths/resolutions must not break the icon match.
      for (int oy=-1;oy<=1;oy++) for (int ox=-1;ox<=1;ox++) {
        int x=p[0]+1+ox, y=p[1]+1+oy;
        if (x<0||y<0||x+24>b.Width||y+24>b.Height) continue;
        int g=0, k=0, nn=0;
        for (int yy=0;yy<24;yy++) for (int xx=0;xx<24;xx++) {
          if (xx>=10 && yy>=13) continue;
          Color q=b.GetPixel(x+xx,y+yy);
          int d=Math.Abs(q.R-lureIcon[k]) + Math.Abs(q.G-lureIcon[k+1]) + Math.Abs(q.B-lureIcon[k+2]);
          if (d<=30) g++;
          k+=3; nn++;
        }
        if (g>good) good=g;
        n=nn;
      }
      if (bestG<0 || good*bestN>bestG*n) { bestG=good; bestN=n; bestR=r; bestC=c; }
    }
    if (bestR>=0 && bestG*100>=bestN*60) return new int[]{bestR,bestC,bestG};
    return new int[]{-1,-1,bestG};
  }
  static bool MaskBit(byte[] bits,int i){ return (bits[i>>3] & (1 << (7-(i&7)))) != 0; }
  // Match title + description on the right-hand inventory panel. Pixel-font
  // glyphs are fixed, so the captured masks are exact. Returns
  // {ok, titleMismatch, descMismatch, titleInk, descInk}.
  public static int[] LurePanel(Bitmap b) {
    NeedLureTpl();
    int dx=DXB(b), dy=DY(b);
    int rtm=99999, rdm=99999, rti=0, rdi=0;
    for (int oy=-1;oy<=1;oy++) for (int ox=-1;ox<=1;ox++) {
      int tx=780+dx+ox, ty=272+dy+oy, tm=0, ti=0;
      for (int yy=0;yy<22;yy++) for (int xx=0;xx<149;xx++) {
        int x=tx+xx, y=ty+yy; bool on=false;
        if (x>=0&&y>=0&&x<b.Width&&y<b.Height) {
          Color c=b.GetPixel(x,y);
          on=(c.R>=50&&c.R<=135&&c.G>=140&&c.G<=215&&c.B>=220);
        }
        if (on) ti++;
        if (on != MaskBit(lureTitle, yy*149+xx)) tm++;
      }
      int qx=744+dx+ox, qy=304+dy+oy, dm=0, di=0;
      for (int yy=0;yy<65;yy++) for (int xx=0;xx<193;xx++) {
        int x=qx+xx, y=qy+yy; bool on=false;
        if (x>=0&&y>=0&&x<b.Width&&y<b.Height) {
          Color c=b.GetPixel(x,y);
          on=(c.R>=170&&c.G>=170&&c.B>=170);
        }
        if (on) di++;
        if (on != MaskBit(lureDesc, yy*193+xx)) dm++;
      }
      if (tm+dm < rtm+rdm) { rtm=tm; rdm=dm; rti=ti; rdi=di; }
    }
    bool ok = rti>=340 && rti<=560 && rtm<=45 && rdi>=1100 && rdi<=1650 && rdm<=120;
    return new int[]{ok?1:0, rtm, rdm, rti, rdi};
  }

  // ---- Oasis: Mobius Desert fishing -------------------------------------
  // Templates from live screenshots: Repel icon (24x24), cyan title (149x22)
  // and white description (193x65) in the right-hand bag panel; "Casts: 0"
  // white glyphs (55x9); enemy name "Plesiomon" white glyphs (50x9) inside the
  // maroon battle ribbon.
  static readonly string REPEL_ICON_B64="Y2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxnJwpnJwp5zEh5zEhnJwpnJwpnJwpnJwpnJwpnJwptbXGtbXGtbXGtbXGnJwpnJwp5zEh5zEhnJwpnJwpY2MxY2MxY2MxY2MxnJwpnJwp5zEh5zEhnJwpnJwpnJwpnJwpnJwpnJwptbXGtbXGtbXGtbXGnJwpnJwp5zEh5zEhnJwpnJwpY2MxY2MxY2MxY2Mx5zEh5zEhnJwpnJwpnJwpnJwpnJwpnJwptbXGtbXGnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwp5zEh5zEhY2MxY2MxY2MxY2Mx5zEh5zEhnJwpnJwpnJwpnJwpnJwpnJwptbXGtbXGnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwp5zEh5zEhY2MxY2MxY2MxY2MxnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwptbXGtbXGtbXGtbXGnJwpnJwpnJwpnJwpnJwpnJwpY2MxY2MxY2MxY2MxnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwptbXGtbXGtbXGtbXGnJwpnJwpnJwpnJwpnJwpnJwpY2MxY2MxY2MxY2MxnJwpnJwp5zEh5zEhnJwpnJwpnJwpnJwptbXGtbXGnJwpnJwpnJwpnJwpnJwpnJwp5zEh5zEhnJwpnJwpY2MxY2MxY2MxY2MxnJwpnJwp5zEh5zEhnJwpnJwpnJwpnJwptbXGtbXGnJwpnJwpnJwpnJwpnJwpnJwp5zEh5zEhnJwpnJwpY2MxY2MxY2MxY2MxnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwp/4Qp/4QpWjkhWjkhnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwpY2MxY2MxY2MxY2MxnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwp/4Qp/4QpWjkhWjkhnJwpnJwpnJwpnJwpnJwpnJwpnJwpnJwpY2MxY2MxY2MxY2MxnJwpnJwpnJwpnJwp1jEh1jEh1jEh1jEh1jEh1jEh1jEh1jEh1jEh1jEh1jEh1jEhnJwpnJwpnJwpnJwpY2MxY2MxY2MxY2MxnJwpnJwpnJwpnJwp1jEh1jEh1jEh1jEh1jEh1jEh1jEh1jEh1jEh1jEh1jEh1jEhnJwpnJwpnJwpnJwpY2MxY2MxY2MxY2MxnJwpnJwpISEpISEpQkJSQkJSQkJSQkJSQkJSQkJSQkJS9Pb/QkJSQkJSQkJSQkJSISEp9Pb/9Pb/9Pb/Y2MxY2MxY2MxY2MxnJwpnJwpISEpISEpQkJSQkJSQkJSQkJSQkJSQkJS9Pb/9Pb/DxElQkJSQkJSQkJS9Pb/ISEpISMd9Pb/FhcfY2MxY2MxY2MxnJwpnJwpISEpISEpQkJSQkJSQkJSQkJS/0Ih/0Ih9Pb/9Pb/DxElQkJSQkJSQkJS9Pb/CQodnJwp9Pb/FhcfY2MxY2MxY2MxnJwpnJwpISEpISEpQkJSQkJSQkJSQkJS/0Ih/0Ih/0Ih9Pb/DxElQkJSQkJSQkJSISEpCQodnJwp9Pb/FhcfY2MxY2MxY2MxnJwpnJwpnJwpnJwpISEpISEpQkJSQkJSQkJSQkJS9Pb/9Pb/DxElQkJSISEpISEpnJwpnJwp9Pb/9Pb/FhcfY2MxY2MxY2MxnJwpnJwpnJwpnJwpISEpISEpQkJSQkJSQkJSQkJSQkJS9Pb/DxElQkJSISEpISEpnJwpnJwp9Pb/ISMdFhcfY2MxY2MxY2MxnJwpnJwpnJwpnJwpnJytnJytnJwpnJwpnJwpnJwpnJwp9Pb/ISMdnJwpnJytnJytnJwp9Pb/nJwpISMdY2MxY2MxY2MxY2MxnJwpnJwpnJwpnJwpnJytnJytnJwpnJwpnJwpnJwpnJwp9Pb/ISMdnJwpnJytnJytnJwp9Pb/ISMdnJwpY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2Mx9Pb/9Pb/9Pb/9Pb/Y2MxY2MxY2Mx9Pb/9Pb/9Pb/9Pb/Y2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxY2MxFhcfFhcfFhcfFhcfY2MxY2MxY2MxFhcfFhcfFhcfFhcfY2Mx";
  static readonly string REPEL_TITLE_B64="AAAAAAAACAAAAQAAAAAAAAAAB4AAAAAAAMeAAAwAAAAAAAAAAD4AAAAYAAQ8AMAgAAAAAAAAAAA4AAAAwAAgYAYBAAAAAAAAAAAAwAAABgADAwAwDAAAAAAAAAAABnn4eDAAEBgB+CAAAAAAAAAAAHfv5+GAAIDAD+EAAAAAAAAAAB9z8/OMAAQGAHOIAAAAAAAAAAD7Dw8MYAAgMAMMQAAAAAAAAAAA3/h/4wABAYAYYgAAAAAAAAAABsDDwBgACAwAwxAAAAAAAAAAAB4fNhjAACBgBhkAAAAAAAAAAADZvxmGAAEDADDIAAAAAAAAAAAGeYB4MAAIGAGGQAAAAAAAAAAAAAwAAAAAIAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
  static readonly string REPEL_DESC_B64="CZAmTAAChMmaIAARcESAExhMYXJEwAAABMcfJgABw+fJjgB48ePACYQmELkyYAAAAmCIExgAoQIEgQAkaJDABIITCFyRMAAAATBECYwAUIECQIASNEhwAkEJhC5ImAAAAPHhw8YALjhx48APkj4wAePDzxccTAAAAAAAAAEAAAAAgAAAAAAYAAAAQAAAAAAAAAAAAAEAAAAAQAAAAAAYAAAA4AAAAAAAAAAAAACAAAAAIAAAAAAMAAAAYAAAAAAAAAAGAAAAwAAAAAAwAAADAAggAAABBAAAAAAEAAAAIAAAAAAIAAAAgAQQAAAAggAAAAACAAAAEAAAAAAEAAAAQAIIAAAAQQAAAADjwAcACDi44sACDiY4IAPHhx4AePDgAACQgACADCRcmLADCZImMACCYImAEEyYAABMQAPAAhM8fEAAh8cfCABBM8TACCZ8AAAkIAEgAQkaICAAQgMIBAAgmSJgBBMgAAASEACQAISNEBAAIQHEAgAQTJEwAgmQAAAHHgB8AeHEhxwAeHBBx4AGJnyYAMTHAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAAAAwAACAAAIAIAAA4AAAABAAAAAAIAAAAAAYAABAAAMAEAAAkAAAAAgAAAAAEAAAAAAMAAAgAAGACAAASAAAAAQAAAAAHhw40AAGBw48OABAB4AAJnhwAceADgAABBMEXAADAIgIIABgAmAAEyZMACEAAQAAAg+eLgABg8OEDgAQATAACZM+APCAB4AAAQQJFxgAwSBCAQAIAJjABImQAEhAAkAAAIIEi4wAYJAhAIAEAExgAkTIACQgASAAADDj5cYAPnzwY8APACYwAOJjgB8MAPgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHhhocAAAAAAAAAAAAAAAAAAAAAAAAAAABAwuTAAAAAAAAAAAAAAAAAAAAAAAAAAAAgIXPgAAAAAAAAAAAAAAAAAAAAAAAAAAAQELkBgAAAAAAAAAAAAAAAAAAAAAAAAAAICFyAwAAAAAAAAAAAAAAAAAAAAAAAAAADHi44YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA";
  static readonly string CASTS_ZERO_B64="HAAAgAAADGwAAQAGAATYAAIADABJAcOPDhgAkgCICCAAASQPDhA4AAJNkgQgEMAEmyQIQCGAARx88GPDAAw=";
  static readonly string PLESIO_B64="hIAAAAAAISAAQAAACEjjkc+OWhJFEIqUWfiRQSKlFGAnzkipRRgJAFIqUUYCRRSKlFGBzjkcpORA";
  static byte[] repelIcon, repelTitle, repelDesc, castsZero, plesio;
  static void NeedOasisTpl() {
    if (repelIcon==null) {
      repelIcon=Convert.FromBase64String(REPEL_ICON_B64);
      repelTitle=Convert.FromBase64String(REPEL_TITLE_B64);
      repelDesc=Convert.FromBase64String(REPEL_DESC_B64);
      castsZero=Convert.FromBase64String(CASTS_ZERO_B64);
      plesio=Convert.FromBase64String(PLESIO_B64);
    }
  }
  static bool OWhite(Color c,int thr){ return c.R>=thr&&c.G>=thr&&c.B>=thr; }
  // Full-mask match: ink pixels must be white and background pixels must not.
  static int MatchMask(Bitmap b, byte[] mask, int w, int h, int x0, int y0, int x1, int y1, int thr, int maxBad) {
    int best=999999;
    if (x0<0)x0=0; if (y0<0)y0=0; if (x1>b.Width-w)x1=b.Width-w; if (y1>b.Height-h)y1=b.Height-h;
    for(int y=y0;y<=y1;y++) for(int x=x0;x<=x1;x++){
      int bad=0;
      for(int yy=0;yy<h&&bad<=maxBad;yy++) for(int xx=0;xx<w;xx++){
        Color c=b.GetPixel(x+xx,y+yy);
        if(OWhite(c,thr)!=MaskBit(mask,yy*w+xx)){ bad++; if(bad>maxBad) break; }
      }
      if(bad<best){ best=bad; if(best==0) return 0; }
    }
    return best;
  }
  static bool BW(byte[] buf,int i,int thr){ return buf[i]>=thr && buf[i+1]>=thr && buf[i+2]>=thr; }
  static byte[] LockBuf(Bitmap b,int x0,int y0,int rw,int rh,out int stride,out int bpp){
    var d=b.LockBits(new Rectangle(x0,y0,rw,rh), System.Drawing.Imaging.ImageLockMode.ReadOnly, b.PixelFormat);
    stride=d.Stride; bpp=System.Drawing.Image.GetPixelFormatSize(b.PixelFormat)/8;
    byte[] buf=new byte[stride*rh]; Marshal.Copy(d.Scan0,buf,0,buf.Length); b.UnlockBits(d);
    return buf;
  }
  public static int CastsZero(Bitmap b) {
    NeedOasisTpl();
    int W=b.Width,H=b.Height;
    int x0=(int)(W*0.40), y0=(int)(H*0.66), x1=(int)(W*0.58), y1=(int)(H*0.76);
    if (x1>W-55) x1=W-55; if (y1>H-9) y1=H-9;
    if (x1<x0 || y1<y0) return 0;
    int rw=x1-x0+1, rh=y1-y0+1, stride, bpp;
    byte[] buf=LockBuf(b,x0,y0,rw,rh,out stride,out bpp);
    // Cheap anchors: top stroke of "C a s" must be white before the full mask.
    for(int y=0;y<=rh-9;y++) for(int x=0;x<=rw-55;x++){
      int ro=y*stride+x*bpp;
      if (!BW(buf,ro+3*bpp,170)||!BW(buf,ro+4*bpp,170)||!BW(buf,ro+5*bpp,170)||
          !BW(buf,ro+24*bpp,170)||!BW(buf,ro+stride+2*bpp,170)||!BW(buf,ro+stride+3*bpp,170)||
          !BW(buf,ro+stride+5*bpp,170)||!BW(buf,ro+stride+6*bpp,170)) continue;
      int bad=0;
      for(int yy=0;yy<9&&bad<=25;yy++){ int ro2=(y+yy)*stride+x*bpp;
        for(int xx=0;xx<55;xx++){
          if(BW(buf,ro2+xx*bpp,170)!=MaskBit(castsZero,yy*55+xx)){ bad++; if(bad>25) break; }
        }
      }
      if(bad<=25) return 1;
    }
    return 0;
  }
  public static int Plesiomon(Bitmap b) {
    NeedOasisTpl();
    int W=b.Width,H=b.Height,w=50,h=9;
    int x0=(int)(W*0.45), x1=W-w-2, y0=(int)(H*0.01), y1=(int)(H*0.30);
    if (x1<x0 || y1<y0) return 0;
    int rw=x1-x0+1, rh=y1-y0+1, stride, bpp;
    byte[] buf=LockBuf(b,x0,y0,rw,rh,out stride,out bpp);
    int best=999999;
    for(int y=0;y<=rh-h;y++) for(int x=0;x<=rw-w;x++){
      int ro=y*stride+x*bpp;
      // Anchor on the first stroke of "P" (template ink at 0,0 / 0,1 / 0,2).
      if(!BW(buf,ro,180)||!BW(buf,ro+stride,180)||!BW(buf,ro+2*stride,180)) continue;
      int bad=0, maroon=0;
      for(int yy=0;yy<h;yy++){ int ro2=(y+yy)*stride+x*bpp;
        for(int xx=0;xx<w;xx++){
          int i=ro2+xx*bpp, bb=buf[i], gg=buf[i+1], rr=buf[i+2];
          if(Math.Abs(rr-180)<=25&&Math.Abs(gg-50)<=25&&Math.Abs(bb-66)<=25) maroon++;
          if((rr>=180&&gg>=180&&bb>=180)!=MaskBit(plesio,yy*w+xx)) bad++;
        }
      }
      if(maroon<70) continue;
      if(bad<best) best=bad;
    }
    return best<=25?1:0;
  }
  // Repel icon: same 24x24 cell template as Triple Lure, bottom-right masked.
  public static int[] FindRepel(Bitmap b) {
    NeedOasisTpl();
    int dx=DXB(b), dy=DY(b), bestR=-1, bestC=-1, bestG=-1, bestN=1;
    for (int r=0;r<6;r++) for (int c=0;c<10;c++) {
      int[] p=BagCell(dx,dy,r,c); int good=0, n=0;
      for (int oy=-1;oy<=1;oy++) for (int ox=-1;ox<=1;ox++) {
        int x=p[0]+1+ox, y=p[1]+1+oy;
        if (x<0||y<0||x+24>b.Width||y+24>b.Height) continue;
        int g=0, k=0, nn=0;
        for (int yy=0;yy<24;yy++) for (int xx=0;xx<24;xx++) {
          if (xx>=10 && yy>=13) continue;
          Color q=b.GetPixel(x+xx,y+yy);
          int d=Math.Abs(q.R-repelIcon[k]) + Math.Abs(q.G-repelIcon[k+1]) + Math.Abs(q.B-repelIcon[k+2]);
          if (d<=30) g++;
          k+=3; nn++;
        }
        if (g>good) good=g;
        n=nn;
      }
      if (bestG<0 || good*bestN>bestG*n) { bestG=good; bestN=n; bestR=r; bestC=c; }
    }
    if (bestR>=0 && bestG*100>=bestN*60) return new int[]{bestR,bestC,bestG};
    return new int[]{-1,-1,bestG};
  }
  public static int[] RepelPanel(Bitmap b) {
    NeedOasisTpl();
    int dx=DXB(b), dy=DY(b);
    int rtm=99999, rdm=99999, rti=0, rdi=0;
    for (int oy=-1;oy<=1;oy++) for (int ox=-1;ox<=1;ox++) {
      int tx=780+dx+ox, ty=272+dy+oy, tm=0, ti=0;
      for (int yy=0;yy<22;yy++) for (int xx=0;xx<149;xx++) {
        int x=tx+xx, y=ty+yy; bool on=false;
        if (x>=0&&y>=0&&x<b.Width&&y<b.Height) {
          Color c=b.GetPixel(x,y);
          on=(c.R>=50&&c.R<=135&&c.G>=140&&c.G<=215&&c.B>=220);
        }
        if (on) ti++;
        if (on != MaskBit(repelTitle, yy*149+xx)) tm++;
      }
      int qx=744+dx+ox, qy=304+dy+oy, dm=0, di=0;
      for (int yy=0;yy<65;yy++) for (int xx=0;xx<193;xx++) {
        int x=qx+xx, y=qy+yy; bool on=false;
        if (x>=0&&y>=0&&x<b.Width&&y<b.Height) {
          Color c=b.GetPixel(x,y);
          on=(c.R>=170&&c.G>=170&&c.B>=170);
        }
        if (on) di++;
        if (on != MaskBit(repelDesc, yy*193+xx)) dm++;
      }
      if (tm+dm < rtm+rdm) { rtm=tm; rdm=dm; rti=ti; rdi=di; }
    }
    bool ok = rti>=200 && rti<=420 && rtm<=45 && rdi>=700 && rdi<=1250 && rdm<=130;
    return new int[]{ok?1:0, rtm, rdm, rti, rdi};
  }
  // Minimap below the maroon header ribbon (always bg 180,50,66, 153x17 at
  // 930 client width). Interior sits 141 px left of the ribbon right edge and
  // 7 px below its bottom. Returns {ok, markerX, markerY, lakePx, dots, dir,
  // boxW} where dir is the arrow toward the nearest path dot: 1 left, 2 up,
  // 3 right, 4 down (0 = none).
  public static int[] OasisMini(Bitmap b) {
    int W=b.Width, H=b.Height, stride, bpp;
    byte[] buf=LockBuf(b,0,0,W,H,out stride,out bpp);
    int rx0=W, rx1=-1, ry0=H, ry1=-1, sx0=W-340; if (sx0<0) sx0=0;
    int yMax=Math.Min(140,H);
    for (int y=0;y<yMax;y++) { int yb=y*stride;
      for (int x=sx0;x<W;x++) {
        int i=yb+x*bpp; int bb=buf[i], gg=buf[i+1], rr=buf[i+2];
        if (Math.Abs(rr-180)<=12 && Math.Abs(gg-50)<=12 && Math.Abs(bb-66)<=12) {
          if(x<rx0)rx0=x; if(x>rx1)rx1=x; if(y<ry0)ry0=y; if(y>ry1)ry1=y;
        }
      }
    }
    int rw=rx1-rx0+1;
    if (rx1<0 || rw<115 || rw>200) return new int[]{0,0,0,0,0,0,0};
    double sc=rw/153.0;
    int ix0=(int)(rx1-141*sc), ix1=rx1;
    int iy0=(int)(ry1+7*sc), iy1=(int)(iy0+126*sc);
    if (ix0<0)ix0=0; if (iy0<0)iy0=0; if (ix1>=W)ix1=W-1; if (iy1>=H)iy1=H-1;
    int bw=ix1-ix0+1, bh=iy1-iy0+1;
    bool[] cy=new bool[bw*bh]; int lake=0; long sig=0;
    for (int y=iy0;y<=iy1;y++) { int yb=y*stride;
      for (int x=ix0;x<=ix1;x++) {
        int i=yb+x*bpp; int bb=buf[i], gg=buf[i+1], rr=buf[i+2];
        bool isCy=(rr>=68&&rr<=95&&gg>=165&&gg<=195&&bb>=235);
        if (isCy) cy[(y-iy0)*bw+(x-ix0)]=true;
        // Cyan marker/dots move as the player walks, so keep them out of the
        // map signature or the same map would hash differently every step.
        if (!isCy && bb>150 && bb-rr>60 && bb-gg>20) { lake++; sig=(sig*1103515245L + ((x-ix0)*131+(y-iy0)*17+1)) % 2147483647L; }
      }
    }
    // components of cyan pixels; biggest >= 6 px is the player marker
    bool[] seen=new bool[bw*bh]; int mx=-1,my=-1,mSize=0,dots=0;
    var dotX=new System.Collections.Generic.List<int>();
    var dotY=new System.Collections.Generic.List<int>();
    var st=new System.Collections.Generic.Stack<int>();
    for (int p=0;p<bw*bh;p++) {
      if (!cy[p]||seen[p]) continue;
      st.Clear(); st.Push(p); seen[p]=true; int n=0,sxx=0,syy=0;
      var pts=new System.Collections.Generic.List<int>();
      while(st.Count>0){ int q=st.Pop(); n++; int qx=q%bw, qy=q/bw; sxx+=qx; syy+=qy; pts.Add(q);
        for(int dy=-1;dy<=1;dy++) for(int dx=-1;dx<=1;dx++){
          int xx=qx+dx, yy=qy+dy;
          if(xx<0||yy<0||xx>=bw||yy>=bh) continue;
          int q2=yy*bw+xx; if(cy[q2]&&!seen[q2]){seen[q2]=true; st.Push(q2);}
        }
      }
      if (n>=3 && n>mSize) { mSize=n; mx=sxx/n; my=syy/n; }
      else { dots+=n; foreach(int q in pts){dotX.Add(q%bw);dotY.Add(q/bw);} }
    }
    int dir=0;
    if (mx>=0 && dotX.Count>0) {
      int bd=99999, nx=0, ny=0;
      for (int i=0;i<dotX.Count;i++){ int ddx=dotX[i]-mx, ddy=dotY[i]-my; int d=ddx*ddx+ddy*ddy; if(d<bd){bd=d;nx=dotX[i];ny=dotY[i];} }
      if (bd>1) {
        int ddx=nx-mx, ddy=ny-my;
        if (Math.Abs(ddx)>=Math.Abs(ddy)) dir=ddx<0?1:3; else dir=ddy<0?2:4;
      }
    }
    return new int[]{1, mx, my, lake, dots, dir, bw, (int)sig};
  }

  static bool IsBorder(Color c) { return c.R>110 && c.R<190 && c.G>60 && c.G<125 && c.B>20 && c.B<100; }
  static bool IsFill(Color c) { return (c.R+c.G+c.B)>330; }

  // HP/DS bars sit inside gold frames; the fill always starts at the frame's
  // left edge, which separates a real bar (even at 9 %, drawn white) from the
  // panel border above it.
  public static int[] HpDs(Bitmap b) {
    int hpPct=-1, dsPct=-1, got=0, lastY=-99, len0=0;
    double sx=Sx(b);
    int xMax=(int)(300*sx), runMax=(int)(175*sx), yMax=(int)(260*sx);
    for (int y=40; y<=Math.Min(yMax,b.Height-1) && got<2; y++) {
      int bx0=-1,bx1=-1,best=0,r=0,rs=-1;
      for (int x=10;x<=Math.Min(xMax,b.Width-1);x++) {
        if (!In(b,x,y)) { r=0; continue; }
        if (IsBorder(b.GetPixel(x,y))) { if (r==0) rs=x; r++; if (r>best) { best=r; bx0=rs; bx1=x; } }
        else r=0;
      }
      if (best<50 || best>runMax) continue;
      // HP and DS sit in frames of the same width, and so does the EXP bar
      // below them; its fill is orange, which is what separates it. Without
      // this test a nearly empty DS bar was skipped (1 px fill, the old rule
      // demanded 2) and the EXP bar was reported as DS: live field 21:00 read
      // 91/69 while the screen showed HP 5108/5418, DS 4/525, EXP ~69%.
      if (got==1 && (best<len0-3 || best>len0+3)) continue;
      if ((y-lastY)<4) continue;
      int fill=0; bool orange=false; Color fc=Color.Empty;
      for (int yy=y+1; yy<=y+3 && yy<b.Height && !orange; yy++) {
        int run=0;
        for (int x=bx0+1; x<=bx1; x++) {
          if (!In(b,x,yy)) break;
          Color c=b.GetPixel(x,yy);
          if (!IsFill(c)) break;
          if (fc.IsEmpty) fc=c;
          // EXP fill is orange (255,156,28); the HP fill is yellow
          // (255,216,74) and both pass R>=200 && B<=80, so the old test threw
          // the HP bar away and scored the DS bar as HP: live 08:08 on a
          // 919x740 client read hp=66 ds=-1 while the screen showed HP
          // 1401/5816 (24%) and DS 364/829. G separates them by 60 px.
          if (c.R>=200 && c.G<=190 && c.B<=80) { orange=true; break; }
          run++;
        }
        if (run>fill) fill=run;
      }
      if (orange) continue;
      // A nearly empty DS bar still draws one px (measured 1 px blue while the
      // EXP bar below drew 58 px orange); empty HP is not a bar worth reading.
      if (fill<2 && got==0) continue;
      if (fill<1) continue;
      int pct = fill*100/best;
      // Full HP fills green (110,230,154); any damage turns the fill yellow
      // (255,216,74) or red - R above G. Bar rounding can print 100% for a
      // yellow bar that is 1 px short, so cap a non-green fill at 99: the HUD
      // says "damaged" even when the width says full.
      if (got==0 && !fc.IsEmpty && fc.R > fc.G && pct > 99) pct = 99;
      // A full green bar measured 97% (the frame's 2 edge px are not fill);
      // that made HEAL-Below-100 open the bag every 20 s on a full party.
      if (got==0 && !fc.IsEmpty && fc.G > fc.R && fill >= best-2) pct = 100;
      if (got==0) { hpPct=pct; len0=best; } else dsPct=pct;
      got++; lastY=y;
    }
    return new int[]{hpPct,dsPct};
  }

  // ---- fishing ----------------------------------------------------------
  // A blue/white fish bubble appears over the water; Space casts, then a
  // timing bar ("Lemparkan") sweeps a hollow cursor. The bar is a fixed
  // pattern relative to window width: green safe zones, lavender dead zones,
  // and a small yellow block at the right end. The cursor is two white rings
  // whose outer edges average to its centre; because the ring interior is
  // hollow it shows whatever bar colour sits beneath, so the colour sampled
  // AT the centre tells green (safe) versus lavender (dead) directly.
  // LockBits is used because per-pixel GetPixel over these regions starved
  // the window capture and made GetWindowRect fail.
  static bool FGreen(int r,int g,int bl){ return g>=180&&r<=135&&bl<=70; }
  static bool FYellow(int r,int g,int bl){ return r>=230&&g>=230&&bl>=80&&bl<=160; }
  static bool FLav(int r,int g,int bl){ return Math.Abs(r-140)<=14&&Math.Abs(g-148)<=14&&bl>=235; }
  static bool FWhite(int r,int g,int bl){ return r>=240&&g>=240&&bl>=240; }
  // Hook icon fill: white phase, or the pale-blue phase which the game tints at
  // night (day 159,174,224 -> night 107,129,203). Match by hue, not exact colour:
  // red and green stay close together while blue sits 30-90 above them. Vivid
  // sprite blues have a much darker red and are rejected by r>=90.
  static bool FHookFill(int r,int g,int bl){
    if(r>=235&&g>=235&&bl>=235) return true;
    if(r<90) return false;
    int dr=g-r; if(dr<-30||dr>30) return false;
    int db=bl-g; return db>=30&&db<=90&&bl>=150; }
  static bool FHookAcc(int r,int g,int bl){ return bl>=200&&g>=70&&g<=175&&r<=130&&(bl-g)>=55; }
  // Returns {bubble, barPresent, cursorX, known, centerColor, gStart, gEnd, yellowStart, row}
  public static int[] FishScan(Bitmap b) {
    int W=b.Width,H=b.Height;
    var data=b.LockBits(new Rectangle(0,0,W,H), System.Drawing.Imaging.ImageLockMode.ReadOnly, b.PixelFormat);
    int stride=data.Stride, bpp=System.Drawing.Image.GetPixelFormatSize(b.PixelFormat)/8;
    byte[] buf=new byte[stride*H]; Marshal.Copy(data.Scan0,buf,0,buf.Length); b.UnlockBits(data);
    // Bubble: the fishing hook icon floats above the player anywhere on
    // screen, so scan the whole playfield for it instead of a fixed band.
    // It animates between a white fill and a pale-blue fill, both ~63x81 px at
    // 1300 wide, with vivid-blue accents (~330 px) inside and a dark outline.
    // So: cluster the fill colour, keep tall-ish blobs of hook size, and require
    // the accents. Sprites and HUD text fail the size or the accent test.
    double sx = W/1300.0;
    int minArea=(int)(1200*sx*sx), maxArea=(int)(14000*sx*sx);
    int minW=(int)(40*sx), maxW=(int)(120*sx), minH=(int)(40*sx), maxH=(int)(120*sx);
    int minAcc=(int)(100*sx*sx);
    int bub=0;
    {
      int x0=(int)(W*0.06), x1=(int)(W*0.94), y0=(int)(H*0.05), y1=(int)(H*0.86);
      if (mask==null || maskW!=W || maskH!=H) { mask=new bool[W*H]; maskW=W; maskH=H; }
      for(int y=y0;y<y1;y++){ int row=y*stride;
        for(int x=x0;x<x1;x++){ int i=row+x*bpp; int bl=buf[i],g=buf[i+1],r=buf[i+2];
          mask[y*W+x] = FHookFill(r,g,bl); } }
      for(int y=y0;y<y1 && bub==0;y++) for(int x=x0;x<x1 && bub==0;x++){
        int p=y*W+x; if(!mask[p]) continue;
        stack.Clear(); stack.Push(p); mask[p]=false;
        int n=0,mnx=x,mxx=x,mny=y,mxy=y;
        while(stack.Count>0){ int q=stack.Pop(); n++;
          int qx=q%W, qy=q/W;
          if(qx<mnx)mnx=qx; if(qx>mxx)mxx=qx; if(qy<mny)mny=qy; if(qy>mxy)mxy=qy;
          // 4-connectivity: diagonal bridges would merge the icon into
          // neighbouring white sprites
          if(qx>x0 && mask[q-1]){ mask[q-1]=false; stack.Push(q-1); }
          if(qx<x1-1 && mask[q+1]){ mask[q+1]=false; stack.Push(q+1); }
          if(qy>y0 && mask[q-W]){ mask[q-W]=false; stack.Push(q-W); }
          if(qy<y1-1 && mask[q+W]){ mask[q+W]=false; stack.Push(q+W); } }
        int cw=mxx-mnx+1, ch=mxy-mny+1;
        if(n<minArea || n>maxArea || cw<minW || cw>maxW || ch<minH || ch>maxH) continue;
        double ratio=(double)ch/cw; if(ratio<0.65 || ratio>1.65) continue;
        int acc=0;
        for(int yy=mny;yy<=mxy;yy++){ int row=yy*stride;
          for(int xx=mnx;xx<=mxx;xx++){ int i=row+xx*bpp; if(FHookAcc(buf[i+2],buf[i+1],buf[i])) acc++; } }
        if(acc<minAcc) continue;
        bub=(int)(n/(sx*sx));   // size-normalised so the threshold works at any window size
      }
    }
    // bar row: lower band row with the most yellow pixels
    int rx0=(int)(W*0.28),rx1=(int)(W*0.72),ry0=(int)(H*0.70),ry1=(int)(H*0.84);
    int bestRow=-1,bestY=0;
    for(int y=ry0;y<=ry1;y++){ int row=y*stride; int n=0;
      for(int x=rx0;x<=rx1;x++){ int i=row+x*bpp; if(FYellow(buf[i+2],buf[i+1],buf[i])) n++; }
      if(n>bestY){bestY=n;bestRow=y;} }
    if(bestRow<0 || bestY<5) return new int[]{bub,0,-1,0,0,0,0,0,0,bestRow};
    int row2=bestRow*stride;
    int widestLen=0,gS=0,gE=0,run=0,rS=0; int yStart=-1,wMin=99999,wMax=-1,lavN=0,gN=0;
    for(int x=rx0;x<=rx1;x++){ int i=row2+x*bpp; int bl=buf[i],g=buf[i+1],r=buf[i+2];
      if(FGreen(r,g,bl)){ gN++; if(run==0)rS=x; run++; if(run>widestLen){widestLen=run;gS=rS;gE=x;} } else run=0;
      if(FYellow(r,g,bl) && yStart<0) yStart=x;
      if(FLav(r,g,bl)) lavN++;
      if(FWhite(r,g,bl)){ if(x<wMin)wMin=x; if(x>wMax)wMax=x; } }
    // The zone layout is regenerated per cast, so the green zones are not one
    // long run: a bar can be green 12 px / yellow / lavender / green 9 px ...
    // What proves the bar is green pixels present at all plus a yellow block;
    // the field has neither (grass green is g~121, failing FGreen).
    if(yStart<0 || gN<8) return new int[]{bub,0,-1,0,0,0,0,(yStart<0?0:yStart),0,bestRow};
    int cur=-1,known=0,span=0,cc=0;
    if(wMax>=0){ span=wMax-wMin; if(span>=14&&span<=30){ cur=(wMin+wMax)/2; known=1;
      int i=row2+cur*bpp; int bl=buf[i],g=buf[i+1],r=buf[i+2];
      if(FGreen(r,g,bl)) cc=1; else if(FLav(r,g,bl)) cc=2; else if(FYellow(r,g,bl)) cc=3; } }
    return new int[]{bub,1,cur,known,cc,gS,gE,(yStart<0?0:yStart),span,bestRow};
  }
  // ---- fishing timing bar -----------------------------------------------
  // Measured on the real bar at 1034x760: a blue frame (57,41,181), cyan trims
  // (90,231,255), solid green zones (90,206,0) and a hollow cursor with white
  // and grey rails. Those exact colours in one row keep battle HUD rows out.
  static bool FBarBlue(int r,int g,int bl){ return Math.Abs(r-57)<=6&&Math.Abs(g-41)<=6&&bl>=165&&bl<=200; }
  static bool FBarGrey(int r,int g,int bl){ return Math.Abs(r-148)<=6&&Math.Abs(g-148)<=6&&Math.Abs(bl-148)<=6; }
  static bool FBarCyan(int r,int g,int bl){ return Math.Abs(r-90)<=8&&Math.Abs(g-231)<=10&&bl>=245; }
  static bool FBarYellow(int r,int g,int bl){ return r>=235&&g>=235&&bl>=80&&bl<=160; }
  static bool FBarDarkGrey(int r,int g,int bl){ return Math.Abs(r-90)<=6&&Math.Abs(g-90)<=6&&Math.Abs(bl-90)<=6; }
  static bool FBarZone(int cc,int r,int g,int bl){
    if(cc==1) return FGreen(r,g,bl);
    if(cc==2) return FLav(r,g,bl);
    if(cc==4) return FBarGrey(r,g,bl);
    if(cc==5) return FBarYellow(r,g,bl);
    return false; }
  // Returns {present, cur, cc, row, extent, blueN, greenN, cyanN, wgN, runMin, runMax, leftEnd, rightEnd}
  // The widget is drawn around the player, so the whole playfield is scanned.
  // A real bar is proven by its blue frame (57,41,181), cyan trims
  // (90,231,255) plus coloured zones (90,206,0 and friends) and a hollow
  // cursor with white/grey rails. The cluster is built from every widget
  // colour, because the cursor and the lavender blocks break the coloured
  // zones into pieces; the frame/zone counts are then checked inside that
  // cluster, so unrelated blue UI on the same row can no longer stretch or
  // shrink the measurement (that bug hid whole bars and caused the
  // "fish no hook" stall). The scored row is the one whose cursor interior
  // sits on a zone colour, not the border row that is all cyan inside.
  // cc: 1 green, 2 lavender, 3 blue frame, 4 grey, 5 yellow, 0 unknown.
  public static int[] FishBar(Bitmap b) {
    int W=b.Width,H=b.Height;
    var data=b.LockBits(new Rectangle(0,0,W,H), System.Drawing.Imaging.ImageLockMode.ReadOnly, b.PixelFormat);
    int stride=data.Stride, bpp=System.Drawing.Image.GetPixelFormatSize(b.PixelFormat)/8;
    byte[] buf=new byte[stride*H]; Marshal.Copy(data.Scan0,buf,0,buf.Length); b.UnlockBits(data);
    double sx=W/1300.0;
    int x0=(int)(W*0.04), x1=(int)(W*0.96), y0=(int)(H*0.55), y1=(int)(H*0.95);
    int gapMax=(int)(6*sx), minE=(int)(100*sx), maxE=(int)(640*sx);
    int[] idx=new int[W];
    int best=-1,row=-1,ext=0,blN=0,grN=0,cyN=0,wgN=0,barMin=0,barMax=0,bCur=-1,bCc=0;
    for(int y=y0;y<y1;y++){
      int ro=y*stride, n=0;
      for(int x=x0;x<x1;x++){
        int i=ro+x*bpp; int b1=buf[i],g1=buf[i+1],r1=buf[i+2];
        if(FGreen(r1,g1,b1)||FBarBlue(r1,g1,b1)||FBarCyan(r1,g1,b1)||FLav(r1,g1,b1)||
           FWhite(r1,g1,b1)||FBarGrey(r1,g1,b1)||FBarDarkGrey(r1,g1,b1)||FBarYellow(r1,g1,b1)) idx[n++]=x;
      }
      if(n<20) continue;
      int s=0, bestLen=0, bS=0, bE=0;
      for(int k=1;k<=n;k++){
        if(k==n || idx[k]-idx[k-1]>gapMax){ int len=idx[k-1]-idx[s]; if(len>bestLen){ bestLen=len; bS=idx[s]; bE=idx[k-1]; } s=k; }
      }
      if(bestLen<minE || bestLen>maxE) continue;
      int bl=0, gr=0, cy=0, wg=0, wmin=99999, wmax=-1;
      for(int x=bS;x<=bE;x++){
        int i=ro+x*bpp; int b1=buf[i],g1=buf[i+1],r1=buf[i+2];
        if(FGreen(r1,g1,b1)) gr++;
        if(FBarBlue(r1,g1,b1)) bl++;
        if(FBarCyan(r1,g1,b1)) cy++;
        if(FWhite(r1,g1,b1)||FBarGrey(r1,g1,b1)) wg++;
        if(FWhite(r1,g1,b1)){ if(x<wmin)wmin=x; if(x>wmax)wmax=x; }
      }
      if(bl<10 || gr<15 || cy<4) continue;
      int cur=-1,cc=0;
      if(wmax>=0 && (wmax-wmin)>=(int)(10*sx) && (wmax-wmin)<=(int)(40*sx)){
        cur=(wmin+wmax)/2;
        int i=ro+cur*bpp; int b1=buf[i],g1=buf[i+1],r1=buf[i+2];
        if(FGreen(r1,g1,b1)) cc=1;
        else if(FLav(r1,g1,b1)) cc=2;
        else if(FBarBlue(r1,g1,b1)) cc=3;
        else if(FBarGrey(r1,g1,b1)) cc=4;
        else if(FBarYellow(r1,g1,b1)) cc=5;
      }
      int score=gr+(cc>=1 && cc<=5 && cc!=3 ? 10000 : 0);
      if(score>best){ best=score; row=y; ext=bestLen; blN=bl; grN=gr; cyN=cy; wgN=wg; barMin=bS; barMax=bE; bCur=cur; bCc=cc; }
    }
    if(row<0) return new int[]{0,-1,0,-1,0,0,0,0,0,0,0,0,0};
    int ro2=row*stride;
    int cur2=bCur, cc2=bCc, rMin=0, rMax=0;
    if(cc2!=0 && cc2!=3 && cur2>=0){
      rMin=cur2; rMax=cur2;
      while(rMin>barMin){ int i=ro2+(rMin-1)*bpp; if(!FBarZone(cc2,buf[i+2],buf[i+1],buf[i])) break; rMin--; }
      while(rMax<barMax){ int i=ro2+(rMax+1)*bpp; if(!FBarZone(cc2,buf[i+2],buf[i+1],buf[i])) break; rMax++; }
    }
    return new int[]{1,cur2,cc2,row,ext,blN,grN,cyN,wgN,rMin,rMax,barMin,barMax};
  }
}
'@ -ReferencedAssemblies System.Drawing

if ($Probe -ne "") {
  $ProbeList = @($Probe -split ',' | Where-Object { $_ })
  "{0,-18} {1,-10} {2,4} {3,4} {4,4} {5,5} {6,5} {7,5} {8,5} {9,4} {10,4} {11,4} {12,4} {13,4} {14,3}" -f `
    "file","size","cb","hp","ds","r","bar","map","invPct","inv","win","dia","sdim","bsel","n"
  foreach ($f in $ProbeList) {
    if (-not (Test-Path $f)) { "$f missing"; continue }
    $b = [System.Drawing.Bitmap]::FromFile((Resolve-Path $f))
    if ($ForceW -gt 0 -and $ForceH -gt 0) {
      $s = New-Object System.Drawing.Bitmap $ForceW,$ForceH
      $g = [System.Drawing.Graphics]::FromImage($s)
      $g.DrawImage($b,0,0,$ForceW,$ForceH); $g.Dispose()
      $b.Dispose(); $b = $s
    }
    [F17]::Prepare($b)
    $hd = [F17]::HpDs($b)
    $pl = [F17]::Plate($b)
    $bs = [F17]::BarSel($b)
    "{0,-18} {1,-10} {2,4} {3,4} {4,4} {5,5} {6,5} {7,5} {8,5} {9,4} {10,4} {11,4} {12,4} {13,4} {14,3}" -f `
      (Split-Path $f -Leaf),"$($b.Width)x$($b.Height)",[F17]::CB,$hd[0],$hd[1],$pl[1],`
      [F17]::BarWhite($b),[F17]::MapHeader($b),[F17]::InvPct($b),[F17]::InvTitle($b),[F17]::WinTitle($b),[F17]::DialogWhite($b),[F17]::SkillDim($b),$bs[0],$bs[1]
    if ($Fish) { $fs = [F17]::FishScan($b); "   FISH " + ($fs -join '|') }
    "   BATTLE enemy=$([F17]::EnemyCount($b)) adv=$([F17]::TargetHint($b))"
    if ($Lure) {
      $lt = [F17]::LureTimer($b); $fl = [F17]::FindLure($b); $lu = [F17]::BagCursor($b); $lp = [F17]::LurePanel($b)
      "   LURE timer=$lt find=$($fl -join ',') cursor=$lu panel=$($lp -join ',')"
    }
    if ($Oasis -or $Lure) {
      $sw = [Diagnostics.Stopwatch]::StartNew()
      $oMini = [F17]::OasisMini($b); $oCasts = [F17]::CastsZero($b); $oPl = [F17]::Plesiomon($b)
      $oRep = [F17]::FindRepel($b); $oRp = [F17]::RepelPanel($b)
      $sw.Stop()
      "   OASIS mini=$($oMini -join ',') casts=$oCasts plesio=$oPl repel=$($oRep -join ',') rpanel=$($oRp -join ',') ms=$($sw.ElapsedMilliseconds)"
    }
    $b.Dispose()
  }
  exit 0
}

$h = [F17]::Find("DW3 Online")
if ($h -eq [IntPtr]::Zero) { "game window not found"; exit 1 }
$logDir = Split-Path -Parent $LogPath
if ($logDir -and -not (Test-Path -LiteralPath $logDir)) {
  New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}
"hwnd=$h log=$LogPath"
"dw3-auto-farm v$BotVersion  mode=" + $(if ($Trade -gt 0) { "TRADE (arah kanan x$Trade di pasar tab Jual)" } elseif ($Fish) { "FISH (diam di tepi air, cast otomatis)" } elseif ($Lure) { "FARMING 3LURE (A-D + Triple Lure 1h otomatis saat timer atas-tengah tidak aktif)" } else { "FARM (A-D)" }) + `
  "  durasi=" + $(if ($Seconds -le 0) { "tanpa batas (Ctrl+C untuk berhenti)" } else { "$([int]($Seconds/60)) menit" })
"time,event,hp,ds,plate,note" | Set-Content $LogPath

# --- Trade mode -------------------------------------------------------------
# The market's "Banyak" stepper (tab Jual) adds one item per Right arrow press
# while an item is selected; the owner confirmed 27 Dec 2026 that the + button
# is keyboard driven with Right. Only Right is posted here (VK 0x27, scan 0x4D,
# extended): no mouse, no Z, no Enter, and the market is opened by the player.
# Trade mode does not capture the screen or fight; it is a finite key burst that
# ends by itself (and by Ctrl+C / GUI stop, which releases Right via key-up).
if ($Trade -gt 0) {
  $tradeN = [Math]::Max(1, [Math]::Min(1000, $Trade))
  $tStart = Get-Date
  $ts = $tStart.ToString("HH:mm:ss")
  "$ts TRADE arah kanan x$tradeN - buka pasar DW3 tab Jual dengan item terpilih"
  Start-Sleep -Milliseconds 450
  $sent = 0
  for ($i = 1; $i -le $tradeN; $i++) {
    [F17]::Key($h, 0x27, 0x4D, $true)
    $sent++
    if (($i % 25) -eq 0 -or $i -eq $tradeN) {
      $tn = (Get-Date).ToString("HH:mm:ss")
      "$tn TRADE tambah item $i/$tradeN"
      "$tn,trade_add,$i,$tradeN,-,arah kanan" | Add-Content $LogPath
    }
    if ($i -lt $tradeN) { Start-Sleep -Milliseconds 60 }
  }
  $tEnd = Get-Date
  $te = $tEnd.ToString("HH:mm:ss")
  "$te TRADE selesai: $sent tekan arah kanan dalam $([int]($tEnd - $tStart).TotalSeconds) dtk"
  "$te,trade_done,$sent,$tradeN,-,selesai" | Add-Content $LogPath
  exit 0
}

# One field tap: short, and the next key is always the opposite direction
# (W->S, A->D) so the character jitters in place. The old 700 ms legs walked a
# full run per leg, which drifted across the map and could enter a portal and
# change map mid-farm. Clamped so a tap can never become a long hold.
if ($StepMs -lt 40) { $StepMs = 40 }
if ($StepMs -gt 400) { $StepMs = 400 }

$dirs = @( @(0x41,0x1E,'A'), @(0x44,0x20,'D') )
$di = 0
# -Seconds 0 (or negative) means "run until the window is closed or Ctrl+C".
$deadline = if ($Seconds -le 0) { [DateTime]::MaxValue } else { (Get-Date).AddSeconds($Seconds) }
$basics=0; $skillFired=0; $skillNotfound=0; $walks=0
$heals=0; $healFails=0; $healOffUntil=(Get-Date).AddYears(-1); $minHp=100; $unknown=0
$unkStep=0
$turn = 0
# Skill ladder, strongest slot first. MinDs is a floor, not a cost table: a slot
# the pool cannot pay for is drawn greyed out and the press does nothing, which
# the DS-drop check below already catches, so this only has to stop the bot from
# firing a skill into a nearly dry bar. The old floors were the exact V-Breath
# cost (45 of 264-374 = 17 %) and a fraction of Hammer Punch's, so the bot
# skipped skills it could afford: a live partner lists "Shining V Force 199 DS"
# against a 1600 pool, 12 % of the bar, below the 17 % floor - a full DS bar
# still lost the ladder and the whole fight went to the basic attack.
$skillList = @()
foreach ($slotText in ($SkillSlots -split ',')) {
  $slotNo = 0
  if ([int]::TryParse($slotText.Trim(), [ref]$slotNo) -and $slotNo -ge 2) {
    $skillList += @{ Slot = $slotNo; MinDs = 5 }
  }
}
if ($skillList.Count -eq 0) {
  $skillList = @(@{ Slot = 3; MinDs = 5 }, @{ Slot = 2; MinDs = 5 })
}
$skillIdx = 0      # rung of the ladder in use
$skillMiss = 0     # dead turns spent on that rung
$prevDs = -1       # DS read last turn: a rising bar means the pool refilled
$basicRun = 0      # basic attacks in a row, used to re-probe the top rung
# How many basics to wait before probing the top rung again. Silence wears off
# within a few turns, so the first probe comes early; every probe that proves
# nothing backs off (a devolved digimon never gets those slots back) and a single
# fired skill resets it to 3.
$probeWait = 3
# DS cost per skill slot as a bar-percentage, learned from the first cast of that
# slot that actually worked. Empty until then.
$slotCost = @{}
$fledThisBattle = $false
# A flee can fail ("... gagal kabur!" banner) and the fight continues. The flag
# used to be final, so the bot attacked at 2% HP until the digimon died
# (GuSlinger live 13 Dec 10:06: hp 13 -> 2 -> swap, Bearmon 0/4212). Remember
# when the attempt was made and how many were spent, so the flee can be retried
# on the next turn with a short cooldown instead of spamming it.
$fleeAt = Get-Date
$fleeTries = 0
# A soft-locked battle keeps drawing the command bar while nothing advances: the
# partner never takes its turn, so our HP, our DS and the slot span stay frozen.
# $turnAt starts the clock and $stuckStage records which recovery already ran.
$turnAt = Get-Date
$stuckStage = 0
$menuTries = 0
$menuMiss = 0
$confirmTries = 0
$dialogTries = 0
$targetTries = 0
$turnKey = ""
$keyCand = ""
$keyCandRun = 0
$lastHeal = (Get-Date).AddSeconds(-60)
$lastPartyCheck = (Get-Date).AddSeconds(-60)
$logged = $false
$darkFrames = 0
$silentOn = $false
$capFails = 0
$capAltSeen = $false
# Last content-bottom that carried a readable party HUD, and the number of
# consecutive frames whose chat band looked typed-in. Both exist to reject one
# bad frame instead of acting on it (see the transition guard and the chat
# guard in the loop).
$cbGood = 0
$chatRuns = 0
$hpLowRuns = 0
# Ring of the last readable HP values. The bar on this client alternates between
# two boxes on consecutive frames (24, 97, 24, 97 ...), so a "two reads in a row"
# rule never sees two lows and the flee rung never fires; counting lows inside a
# six-frame window survives that flip without letting a one-frame glitch flee.
# The same ring is what makes a death swap visible (four reads above the low
# range after a window inside it), instead of logging the jump as a heal.
$hpWin = New-Object System.Collections.ArrayList
$inBattle = $false
# Time of the last battle_start. A field with encounters answers a jittering
# character within seconds; a safe zone never does, and the bot can stand in one
# for a whole run (live 06:37-06:38: one battle, field_walks=198, then "AMATERASU
# INN 1F" with the character one tile from the exit door it could not cross,
# because W is undone by S and A by D).
$lastBattleAt = Get-Date
$wanderLogAt = -999
$w0 = 0
$fishCasts=0; $fishReels=0; $lastCast=(Get-Date).AddSeconds(-30)
$oasisPhase=0; $oasisLakeSig=0; $oasisNearSig=0; $oasisNearLake=0; $oasisSigSeen=0; $oasisNavAt=(Get-Date); $oasisSteps=0
$oasisRepelIdle=0; $oasisRepelReadyAt=(Get-Date).AddYears(-1); $oasisRepelUses=0; $oasisRepelFails=0
$oasisFlees=0; $oasisType=[int]0
$castWaitUntil=[DateTime]::MinValue; $lastStep=(Get-Date); $reelWaitUntil=[DateTime]::MinValue
$fieldRuns = 0
# Farming 3Lure state. $lureReadyAt gates the next bag visit (backoff on a
# miss/mismatch so the bag is never reopened every frame); $lureInactive
# counts consecutive clear field frames with no timer in the top-centre band.
$lureReadyAt = Get-Date
$lureInactive = 0
$lureUses = 0; $lureFails = 0; $lureSkips = 0

# Confirm key ladder for a battle dialog. The client currently prints the hint
# "Z/Enter", and Z is the safe half of that pair: Enter opens the free-chat box,
# the box keeps keyboard focus, and every later key is typed into it instead of
# the game (measured on the live client: Enter turned ChatTyped 0 -> 304 while Z
# and '2' left it at 0). Enter is therefore never posted - see AGENTS.md
# "Tombol game (WAJIB)". Level 1 = Z only (the normal case), 2 = Z then '2',
# 3 = Z, '2' then Z: the last Z answers a list that the '2' itself opened.
function Confirm { param($hwnd, $level = 1)
  # The command bar's hint row writes "Arrows choose  2/Enter confirm", but on
  # this client Z is the key that actually confirms (tested live: a bare '2'
  # left the Run command waiting, the next Z ended the battle). Enter is still
  # banned - it opens the free chat and keeps keyboard focus - so Z stays. The
  # digit 2 is the second rung for dialogs that drop Z.
  [F17]::Key($hwnd, 0x5A, 0x2C, $false)
  Start-Sleep -Milliseconds 700
  if ($level -ge 2) {
    [F17]::Key($hwnd, 0x32, 0x03, $false)
    Start-Sleep -Milliseconds 600
  }
  if ($level -ge 3) {
    [F17]::Key($hwnd, 0x5A, 0x2C, $false)
    Start-Sleep -Milliseconds 600
    [void](CloseChat $hwnd)
  }
}

# A focused chat entry is the worst state the bot can reach: it swallows every
# key - Z, X, the arrows and the walker's W/A/S/D - so the game goes nowhere.
# That is the shape of farm-092849.log: 92 s in a battle frame (plate 122) with
# HP 84 / DS 64 frozen, 24 attack turns and not one skill fired. Esc closes the
# entry (verified live: the placeholder comes back and the field responds).
# This bot never focuses the box itself because it never posts Enter (v2.26),
# but a human - or an older build - can leave it focused, so the guard stays.
# ChatTyped reads 0 on an idle box, 39 on a focused empty one (the caret) and
# 316 with text in it; 40 ref-px² sits between the idle and the caret.
function CloseChat { param($hwnd)
  $c = [F17]::Cap($hwnd)
  if ($null -eq $c) { return $false }
  $on = [F17]::ChatTyped($c); $sx = $c.Width / 1300.0
  $c.Dispose()
  if ($on -lt [int](40 * $sx * $sx)) { return $false }
  [F17]::Key($hwnd, 0x1B, 0x01, $false)
  Start-Sleep -Milliseconds 300
  "$(Get-Date -Format 'HH:mm:ss'),chat_lock,$script:hp,$script:ds,-,chat entry focused (bright=$on) -> Esc" | Add-Content $script:LogPath
  return $true
}

function Cap { param($hwnd)
  $b = [F17]::Cap($hwnd)
  if ($null -eq $b) { return $null }
  if ([F17]::Bright($b) -ge 12) { return $b }
  # PrintWindow came back black. BitBlt still sees the game, but it reads the
  # screen, so the frame only counts when it carries a game-specific mark: an HP
  # bar or the map header. A terminal or browser covering the game produces
  # neither, and pressing keys on that nonsense is worse than staying blind.
  $b2 = [F17]::CapAlt($hwnd)
  if ($null -ne $b2) {
    $ok = ([F17]::Bright($b2) -ge 12) -and (
      ([F17]::HpDs($b2)[0] -ge 0) -or ([F17]::MapHeader($b2) -ge 200))
    if ($ok) {
      $b.Dispose()
      if (-not $script:capAltSeen) {
        $script:capAltSeen = $true
        Write-Host "$(Get-Date -Format 'HH:mm:ss') CAPTURE PrintWindow hitam - pindah ke BitBlt"
      }
      return $b2
    }
    $b2.Dispose()
  }
  return $b
}

# Panels hide the HP/DS bars, so "no HP reading + the maroon item grid is
# filled" means the inventory, possibly with a dialog on top. X and I close the
# bag itself, and Esc is what the bag's own hint row offers ("Esc kembali" /
# "Esc tutup") for the "PAKAI KE SIAPA?" dialog, so all three are cycled until
# the HUD is readable again.
function GetBarSel {
  param($hwnd)
  $c = Cap $hwnd
  if ($null -eq $c) { return @(0,0) }
  $bs = [F17]::BarSel($c)
  $c.Dispose()
  return $bs
}

# Move the command cursor to a wanted slot by reading the highlighted border
# after every key. Left is never sent on slot 1 (it wraps to the last slot /
# Kabur) and Right stops at the target skill slot, so a refused skill or an
# empty DS pool can only walk left toward slot 1, never into Tukar/devolve/Kabur.
function MoveBarTo {
  param($hwnd, [int]$target, [int]$nSlots, [int]$cur)
  if ($target -lt 1 -or $nSlots -lt 2) { return 0 }
  if ($target -gt $nSlots) { $target = $nSlots }
  for ($step = 0; $step -lt 12; $step++) {
    if ($cur -eq $target) { return $cur }
    if ($cur -lt 1) { return 0 }
    $before = $cur
    $left = ($cur -gt $target)
    $vk = if ($left) { 0x25 } else { 0x27 }
    $sc = if ($left) { 0x4B } else { 0x4D }
    [F17]::Key($hwnd, $vk, $sc, $true)
    $moved = $false
    for ($w = 0; $w -lt 4; $w++) {
      Start-Sleep -Milliseconds 140
      $bs = GetBarSel $hwnd
      if ($bs[1] -gt 0) { $nSlots = $bs[1] }
      $cur = $bs[0]
      if ($cur -ge 1 -and $cur -ne $before) { $moved = $true; break }
    }
    # A stale capture must not make the next loop press the same key again and
    # overshoot the target; abort this turn without Z and re-read next frame.
    if (-not $moved) { return 0 }
  }
  return 0
}

function CloseBag {
  for ($i = 0; $i -lt 6; $i++) {
    $c = Cap $h
    if ($null -eq $c) { return $false }
    $hdd = [F17]::HpDs($c)
    $inv = [F17]::InvPct($c)
    $c.Dispose()
    if ($hdd[0] -ge 0 -or $inv -lt 15) { return $true }
    if (($i % 3) -eq 0) { [F17]::Key($h, 0x1B, 0x01, $false) }
    elseif (($i % 3) -eq 1) { [F17]::Key($h, 0x58, 0x2D, $false) }
    else { [F17]::Key($h, 0x49, 0x17, $false) }
    Start-Sleep -Milliseconds 500
  }
  return $false
}

# Walk the inventory highlight from slot $fromIdx to $toIdx, reading the
# cyan selected-cell border after every arrow. Columns are aligned first,
# then rows, so the cursor never crosses a grid edge (no wrapping into an
# unknown slot). Returns the final index read back, or -1 if the highlight
# stopped moving / could not be read. Used by 3Lure to reach the visually
# located Triple Lure cell, and to put the cursor back on slot 1 afterwards.
function MoveBagCursor {
  param($hwnd, [int]$fromIdx, [int]$toIdx)
  if ($fromIdx -lt 0 -or $toIdx -lt 0 -or $toIdx -gt 59) { return -1 }
  $curIdx = $fromIdx
  for ($step = 0; $step -lt 30; $step++) {
    if ($curIdx -eq $toIdx) { return $curIdx }
    $cr = [int][Math]::Floor($curIdx / 10); $cc = $curIdx % 10
    $tr = [int][Math]::Floor($toIdx / 10); $tc = $toIdx % 10
    if ($cc -lt $tc) { $vk = 0x27; $sc = 0x4D }
    elseif ($cc -gt $tc) { $vk = 0x25; $sc = 0x4B }
    elseif ($cr -lt $tr) { $vk = 0x28; $sc = 0x50 }
    else { $vk = 0x26; $sc = 0x48 }
    [F17]::Key($hwnd, $vk, $sc, $true)
    $seen = -1
    for ($w = 0; $w -lt 5; $w++) {
      Start-Sleep -Milliseconds 120
      $cb = Cap $hwnd
      if ($null -eq $cb) { continue }
      $seen = [F17]::BagCursor($cb)
      $cb.Dispose()
      if ($seen -ge 0 -and $seen -ne $curIdx) { break }
    }
    if ($seen -lt 0 -or $seen -eq $curIdx) { return -1 }
    $curIdx = $seen
  }
  if ($curIdx -eq $toIdx) { return $curIdx }
  return -1
}

while ((Get-Date) -lt $deadline) {
  $img = Cap $h
  if ($null -eq $img) {
    # The handle can die when the game is closed, crashes, or is reopened.
    # Without this the loop would poll a dead handle forever and look "stopped".
    $capFails++
    if ($capFails -eq 1) { "capture gagal - menunggu jendela DW3 Online (bot tetap jalan)" }
    if ($capFails % 16 -eq 0) {
      $nh = [F17]::Find("DW3 Online")
      if ($nh -ne [IntPtr]::Zero) {
        if ($nh -ne $h) { $h = $nh; "window re-acquired hwnd=$h" }
        $capFails = 0
      }
    }
    Start-Sleep -Milliseconds 250; continue
  }
  $capFails = 0
  if (-not $logged) { $w0 = $img.Width; "window=$($img.Width)x$($img.Height) contentBottom=$([F17]::CB)"; $logged = $true }

  # A dark frame is either the window really being minimized/occluded (iconic)
  # or a battle fade/loading screen. Only the iconic case needs the restore;
  # otherwise just wait a short beat. Treating every dark frame as "minimized"
  # cost 1.5 s per battle transition on a normal window.
  if ([F17]::Bright($img) -lt 12) {
    $img.Dispose()
    if ([F17]::IsIconic($h)) {
      [void][F17]::ShowWindow($h, 4)
      "window_minimized -> restore attempted, waiting"
      Start-Sleep -Milliseconds 1500
    } else {
      $darkFrames++
      if ($darkFrames % 400 -eq 1) { "frame gelap (transisi/loading) - menunggu" }
      Start-Sleep -Milliseconds 120
      # A fade/loading screen clears in a few hundred ms. If the frame stays
      # dark for 2.4 s the fight is stuck on a black frame, so send the basic
      # attack sequence (slot 1 = X then Z) every ~720 ms instead of waiting.
      if ($darkFrames -ge 20 -and ($darkFrames % 6) -eq 0) {
        [F17]::Key($h, 0x58, 0x2D, $false)
        Start-Sleep -Milliseconds 80
        [F17]::Key($h, 0x5A, 0x2C, $false)
        if ($darkFrames % 48 -eq 0) {
          $dts = Get-Date -Format 'HH:mm:ss'
          "$dts,dark_basic,$hp,$ds,1,frame gelap $($darkFrames) frame -> X + Z basic" | Add-Content $LogPath
          "$dts DARK frame $($darkFrames) -> basic attack (X + Z)"
        }
      }
    }
    continue
  }
  $darkFrames = 0

  $ts = Get-Date -Format 'HH:mm:ss'
  $sx = $img.Width / 1300.0
  $map = [F17]::MapHeader($img)
  $bar = [F17]::BarWhite($img)
  $invPct = [F17]::InvPct($img)
  # White glyphs of the MENANG! result panel: 534 on the victory screen at
  # 1034x760, 0 on the field, in battle and in the bag. It is the only reliable
  # separator, so the panel can be advanced immediately instead of waiting for
  # a key cycle.
  $win = [F17]::WinTitle($img)
  $chat = [F17]::ChatTyped($img)
  $menu = [F17]::MenuPanel($img)
  $hd  = [F17]::HpDs($img)
  $pl  = [F17]::Plate($img)
  $tanL = [F17]::TanLabel($img)
  $hint = [F17]::HintRow($img)
  $gold = [F17]::BarGold($img)
  $gline = [F17]::BarGoldLine($img)
  $eHp = [F17]::EnemyHp($img)
  $eHud = [F17]::EnemyHud($img)
  $enemyN = 0; $adv = 0
  if ($eHud -ge 2 -or $inBattle) {
    $enemyN = [F17]::EnemyCount($img)
    $adv = [F17]::TargetHint($img)
  }
  $plaque = [F17]::BarPlaque($img)
  $r = $pl[1]
  $hp = $hd[0]; $ds = $hd[1]
  # A death swap replaces the lead and the bar jumps to the next digimon's pool,
  # which is what Snow Mountain live logged as "heal 19 -> 97" and later missed
  # entirely (14:24:28, 16 -> 97). A plain value comparison cannot see it on this
  # client, whose party bar flips between two boxes every frame (24, 97, 24, 97
  # for two minutes at 14:31). So the whole read window has to leave the low
  # range: four consecutive reads with a minimum above 40, after a window whose
  # minimum was below 40.
  if ($hp -ge 0) {
    $winMin = if ($hpWin.Count -gt 0) { ($hpWin | Measure-Object -Minimum).Minimum } else { $hp }
    $lowBefore = @($hpWin | Where-Object { $_ -ge 0 -and $_ -lt 40 }).Count
    $hpWin.Add($hp) | Out-Null
    if ($hpWin.Count -gt 6) { $hpWin.RemoveAt(0) }
    # Two low reads, not one: a single misread frame invents a lead that was
    # never there and logs a death that did not happen (the same glitch that
    # read hp=41 on a 93% bar at 15:29:29 on Central Park).
    if ($lowBefore -ge 2 -and $winMin -ge 0 -and $winMin -lt 40 -and $hpWin.Count -ge 4 -and
        ($hpWin | Where-Object { $_ -ge 0 -and $_ -lt 40 }).Count -eq 0) {
      "$ts,swap,$winMin,$ds,-,lead replaced hp jumped to $hp" | Add-Content $LogPath
      "$ts SWAP lead changed: $winMin% -> $hp%"
      $hpWin.Clear()
    }
  }
  # A bar with almost no fill cannot be measured: at 2/1064 DS the fill is two
  # pixels wide and the detector (which needs >=2 px inside a >=50 px frame)
  # returns -1. Empty DS is therefore not an error - and leaving it as -1 made
  # every threshold below fail, which is exactly the "DS habis, bot diam" case.
  if ($ds -lt 0) { $ds = 0 }
  # A battle fade, a wipe or a panel sliding in darkens the bottom strip, so
  # ContentBottom measures short: live 07:55:18 on a 919x740 client it read 563
  # instead of 731, 23% low. Every band below is scaled from that number, so the
  # same frame reported hp=-1, map=0, chat=114 and win=190 - a panel that does
  # not exist - and the bot answered with Z over the field and the chat entry
  # (farm-065831 07:49..07:53: "panel_advance Z step 22", then chat_lock,
  # menu_close, and a 160 s gap with no battle). A frame whose HUD cannot be
  # read right after the HUD was readable is a transition, not a panel: keep the
  # last good cb and press nothing.
  if ($hp -ge 0) { $cbGood = [F17]::CB }
  elseif ($cbGood -gt 0 -and [F17]::CB -lt [int]($cbGood * 0.92)) {
    $img.Dispose()
    Start-Sleep -Milliseconds 200; continue
  }
  # NB: do not name this $fish - it would collide with the -Fish switch
  # (PowerShell variables are case-insensitive) and the [switch] type
  # constraint would coerce the scan result to $false.
  $fscan = $null; $fbar = $null
  if ($Fish -and $map -ge 300) {
    # The timing bar is checked first: it is cheap and its key press is time
    # critical. The hook-bubble scan (whole playfield + flood fill) only runs
    # while no bar is up, so the reel loop keeps a ~30 ms frame rate.
    $fbar = [F17]::FishBar($img)
    if ($fbar[0] -eq 0) { $fscan = [F17]::FishScan($img) }
  }
  $sdim = [F17]::SkillDim($img)
  $bs0 = [F17]::BarSel($img)
  $barSel = $bs0[0]; $barN = $bs0[1]
  # 3Lure reads the top-centre duration timer from the same field frame, before
  # the capture is disposed. The full-width/height scan is skipped in other modes.
  $lureTimerNow = 0
  if (($Lure -and -not $Fish) -or ($Oasis -and -not $inBattle)) { $lureTimerNow = [F17]::LureTimer($img) }
  $castsZeroNow = 0; $plesioNow = 0; $ojNow = $null
  if ($Oasis) {
    if ($inBattle) { $plesioNow = [F17]::Plesiomon($img) }
    elseif ($map -ge 300) {
      # The label only draws while the minigame bar is up, so the read must
      # run with the bar active (Casts: 0 is the cue to leave the lake).
      $castsZeroNow = [F17]::CastsZero($img)
      if ($castsZeroNow -eq 1 -or $oasisPhase -ne 0) { $ojNow = [F17]::OasisMini($img) }
    }
  }
  $img.Dispose()

  # A real turn also lights the hint row under the bar (measured 888..1250 at
  # 1616, 752 at 1300); the in-battle item submenu keeps the tan label but
  # drops that row to 273. The threshold is scaled by sx squared because it is
  # a pixel count over a two-dimensional region.
  #
  # The label must be at least 20 ref-px wide. A real one measures 61 at slot 1
  # and never below ~30, while the field carries a 5 px bright run in the same
  # band (measured live, 09:50:33 and 09:55:25) and a bright map behind it also
  # cleared $bar. With r>0 the bot declared a battle on the field and posted
  # X/Right/Z, and the Enter of the stall ladder then focused the chat entry,
  # which swallowed every later key.
  #
  # The one exception is a dialog over a battle we are already fighting: it
  # hides the label, so the plate collapses to 1..3 px while the hint row stays
  # lit. That state only exists mid-fight, and the field never reads below 5, so
  # $inBattle is what separates the two (without it the silenced-partner dialog
  # was taken for the field and the bot walked away from its own fight).
  #
  # A full-width label also needs the gold frame of the command bar. The pale
  # pavement of the Mushroom map fills the same band with grey pixels (measured
  # live: plate 49..110, bar >= 400*sx^2) and produced 86 false "turns" in 95 s,
  # each one spending a V-Breath on nothing. The gold frame measured 0 on every
  # one of those field frames and 130..253 px on every real turn, so it is the
  # one signal that separates the two.
  $goldOk = ($gold[0] -ge [int](40 * $sx * $sx)) -and ($gold[1] -ge [int](50 * $sx))
  # A battle screen whose highlighted label reads 0 px is still a battle, but a
  # lit band alone is not proof: live GuSlinger 1F measured bar=3020, gold=90/72
  # and a readable party HUD while standing on the field (the pale floor fills
  # the band and the glowing floor rings read as gold), and the v2.20 rule
  # fought that empty map for minutes - farm-195425, 33 basic rows, hp|ds frozen
  # at 97/67, no turn ever resolved. The command bar's border is one long gold
  # run on a single band row (112..196 px on the wedged battle frames live-now,
  # live-216-now, dw3-live2), while no field row of that map exceeds 12 px.
  # BarGoldLine reports that longest run; it is the signal the field cannot fake.
  $barFrame = $goldOk -and ($gline[0] -ge [int](40 * $sx)) -and ($gline[1] -ge [int](100 * $sx)) -and ($plaque -ge 22)
  # The plate span alone cannot carry a turn: on GuSlinger 1F the pale floor of
  # the command-bar band plus the party HUD's gold read plate=75, gold=43/52 and
  # bar=925 while standing on the map, so "gold frame + 20 px label" declared a
  # battle on the field and the bot spent 25 minutes posting basic attacks into
  # an empty map (farm-054236: 483 basic rows, hp 88 -> 97, ds 1, MENU reopened
  # every 3 s). TanLabel counts the label's own tan glyphs instead of its span:
  # field 11..36 px, every real command bar 1016..1717 px at 1616x939.
  # The hint row alone is not proof of a turn: Shell Beach's snow fills the band
  # and measured bar=15720, hint=344 on a 1105x652 field (farm-101323, standing
  # still), so an unconditional hint test can call the field a turn. A pending
  # confirm inside a live fight is already covered by "inBattle and plate 1..3":
  # that dialog collapses the action label and does not need the hint row.
  #
  # The command bar is not always gold either: Snow Mountain live 13 Dec 08:31
  # drew the six-icon bar with a blue "Run" row and measured gold=24, line=2,
  # goldOk=false, plaque=21 while a Yukidarumon fight waited for input
  # (probe_live2, state_final). The hint row is the other proof there: 216..313
  # in real turns. It is trusted only with a strong enemy HUD (>=20 rows),
  # because field frames also read hint 121..645 with eHud 0..5 (Shell Beach
  # 344, closed result panel 645, pair_a 121/1); a draft without that gate
  # fake-fought the map for three minutes (live 08:38-08:41, battle_start at
  # e=4 with DS never moving). Real snow battles measured 41..46 rows.
  #
  # The gold frame plus a dark plaque is still not enough on Shell Beach: the
  # live v2.27 GUI run (farm-133155, 13:32:12..13:33:00) stood on the field near
  # the cliff and logged 30 basics at e=14, gold=115, plaque>=22 - the cliff
  # behind the fence made the band dark. A battle always carries the enemy HUD,
  # so that is required too (EnemyHud: rows with a 70+ px maroon panel run;
  # field 0 rows, real battle 5..17 rows measured live).
  $turnReady = ($bar -ge (400 * $sx * $sx)) -and ($eHud -ge 2) -and
    ($barFrame -or ($goldOk -and $tanL -ge [int](300 * $sx * $sx)) -or
      ($hint -ge 120 -and $hint -le 900 -and $eHud -ge 20) -or
      ($inBattle -and $r -ge 1 -and $r -le 3))
  # Silenced partner: the command bar is up but skill slots 2-3 are drawn dark.
  # Basic attack only; skills resume by themselves when the icons light again.
  $silent = $sdim -and $turnReady
  if ($silent -and -not $silentOn) {
    "$ts,silence,$hp,$ds,-,skill slots 2-3 dark -> basic only" | Add-Content $LogPath
    "$ts SILENCE skill slots dark -> basic attack only"
  } elseif (-not $silent -and $silentOn) {
    "$ts,silence_end,$hp,$ds,-,skill slots lit -> skills resume" | Add-Content $LogPath
    "$ts SILENCE over -> skills resume"
  }
  $silentOn = $silent

  # The bag wears the MENU panel's clothes: its selected item is the same flat
  # brown bar (run=320) and the "USE ON WHOM?" banner is white text in the
  # WinTitle box, so one frame reads as MENU and the next as a victory panel.
  # Esc ("back") then Z ("use") alternated for four minutes without ever closing
  # the bag in farm-183137 (18:43:32..18:47:49, then again from 18:49:28 until
  # the user stopped it: 366 rows, both keys every second, no heal and no
  # MENANG). InvPct is the one signal the ESC panel cannot fake (it fills the
  # item grid), so a bag frame goes to CloseBag - Esc, X, I - before the MENU
  # rule runs. X is the key the alternation never sent: it cancels "USE ON WHOM?"
  # so the following I can close the bag.
  if ($menu -gt 0 -and $invPct -ge 15) {
    [void](CloseBag)
    $menuTries = 0; $menuMiss = 0
    "$ts,menu_close,$hp,$ds,-,bag read as MENU run=$menu invPct=$invPct win=$win -> close" | Add-Content $LogPath
    "$ts BAG read as MENU (run=$menu, invPct=$invPct) - closing"
    Start-Sleep -Milliseconds 250
    continue
  }

  # The ESC/MENU panel must be cleared before any other key. Its own close key
  # is Esc, so this costs nothing and never activates a row; the walker's arrows
  # over the same screen would move the cursor onto "Tutup game".
  if ($menu -gt 0) {
    [F17]::Key($h, 0x1B, 0x01, $false)
    $menuTries++
    # A panel that ignored Esc must not pin the bot forever. The default row is
    # "Lanjutkan", so Z resumes the game.
    if ($menuTries % 6 -eq 0) {
      Start-Sleep -Milliseconds 300
      [F17]::Key($h, 0x5A, 0x2C, $false)
    }
    # The counter used to be cleared on every single clean frame, and the frames
    # alternate (MENU, panel, MENU, panel), so $menuTries never passed 1 and the
    # Z rung above never fired: farm-183137 logged "try=1" 366 times. Only eight
    # clean frames in a row forget the tries.
    $menuMiss = 0
    "$ts,menu_close,$hp,$ds,-,MENU panel run=$menu try=$menuTries -> Esc" | Add-Content $LogPath
    "$ts MENU panel (run=$menu) -> Esc"
    Start-Sleep -Milliseconds 300
    continue
  }
  $menuMiss++
  if ($menuMiss -ge 8) { $menuTries = 0 }

  # --- freeze clock -------------------------------------------------------
  # Keyed on HP, DS and the enemy HP fill: the plate width jitters between
  # frames on one unchanged screen (measured 122, 112, 101, 132 within seven
  # seconds), and the map header flickers on the same screen, so neither can
  # start or reset the timer. HP and DS only move when the party is hit or a
  # skill is paid for - a basic attack moves neither, which is why a healthy
  # party battle read as frozen (live 10:41: 33 basics at hp=97 ds=1, fled at
  # 40 s, no MENANG). The enemy HP fill is the turn-landed signal: it drops on
  # every landed attack and by a whole bar when an enemy dies. The clock has to
  # run for the panel path too - farm-190320 logged "Z step 2 .. Z step 382"
  # between 19:26 and 19:35 (246 panel_advance rows, hp=11 ds=5 unchanged) on
  # one screen whose hint row read "Panah pilih 2/Enter konfirmasi": the panel
  # cycle has no escalation of its own, so it pressed X/Z/X/I forever.
  # A new key has to hold for a second read before it starts the clock. This
  # client alternates the party bar between two boxes on consecutive frames
  # (Snow Mountain live 14:31..14:42: hp read 24 and 97 on the same screen for
  # two minutes), so every frame looked like progress, the clock never reached
  # 20 s, and the ladder never ran: 73 basics at ds=1 with the enemy HP stuck on
  # 561 and no damage dealt. Requiring two identical reads costs ~1.6 s of clock
  # and makes a one-frame flip invisible.
  $key = "$hp|$ds|$eHp"
  if ($key -ne $turnKey) {
    if ($key -eq $keyCand) { $keyCandRun++ } else { $keyCand = $key; $keyCandRun = 1 }
    if ($keyCandRun -ge 2) {
      $turnKey = $key; $turnAt = Get-Date; $stuckStage = 0; $confirmTries = 0; $dialogTries = 0
      $keyCandRun = 1
    }
  } else {
    $keyCand = $key; $keyCandRun = 1
  }
  $frozen = [int]((Get-Date) - $turnAt).TotalSeconds
  # HP is only readable while the party HUD is drawn; a hit flash or the result
  # panel hides it for a frame and the bar reads a few stray pixels. Live
  # 08:03:48 that produced hp=12 on a party sitting at 82% and the bot pressed
  # Kabur, then attacked again at hp=6 - two turns spent on a bar that was never
  # low. Two low reads are required before leaving a fight, counted inside a
  # six-frame window because this client flips the bar between two boxes.
  $hpLowRuns = @($hpWin | Where-Object { $_ -ge 0 -and $_ -lt $FleeBelow }).Count
  # A wedged turn is not a panel. The command-bar frame on a dark panel
  # ($barFrame) exists only while the bar is up, so an open fight whose screen
  # stopped changing gets the ladder below instead of the blind X/Z/X/I cycle.
  # A stale $inBattle alone must not qualify, or the bot would run the ladder on
  # the field it just walked into; a battle label collapsed to 1..3 px still
  # does, which is the silenced-partner dialog over a live fight.
  $wedged = ($frozen -ge 20) -and ($barFrame -or ($inBattle -and $r -ge 1 -and $r -le 3))

  # A focused chat entry eats every key: the walker's W/A/S/D showed up as
  # "adwsadws..." in the box while the character stood still and HP/DS never
  # moved again. Esc closes it - but Esc on the field opens the MENU, and the
  # brightness probe that used to gate this is dock-dependent. The user moved
  # the chat window from the bottom right to the bottom left, the probe kept
  # reading the bottom right and measured the GuSlinger floor (bright=71), so
  # every pass sent Esc, Esc opened the MENU and nothing ever left it: log
  # 00:23:13 .. 00:23:43, one "CHAT entry was focused" row every 3-4 s.
  # Brightness cannot gate this any more; only a real freeze can. $turnAt is
  # reset on every field frame and on every resolved turn, so this fires only
  # when nothing at all has happened for six seconds.
  # A single bright frame is not a focused entry: a battle banner or a chat
  # message scrolling through the band reads 114..127 for one frame (measured
  # live 07:49:01 and 07:54:01), and Esc on the field opens the MENU, which
  # then costs another key to close. Two frames in a row or nothing.
  if ($chat -ge [int](60 * $sx * $sx)) { $chatRuns++ } else { $chatRuns = 0 }
  # The victory panel is full of white text in that same band and read 241 for
  # two frames at 08:18:48, so it cost an Esc that opened the MENU. Nothing on a
  # result page or the MENU is a focused chat box.
  if ($win -ge 200 -or $menu -gt 0) { $chatRuns = 0 }
  if ($chatRuns -ge 2 -and $frozen -ge 6) {
    [F17]::Key($h, 0x1B, 0x01, $false)
    "$ts,chat_lock,$hp,$ds,-,nothing moved for $frozen s and chat band reads $chat -> Esc" | Add-Content $LogPath
    "$ts CHAT entry was focused (bright=$chat, frozen=${frozen}s) - Esc sent"
    Start-Sleep -Milliseconds 250
    continue
  }

  # A frame with no readable HUD inside a fight is an animation (hit flash,
  # attack name, panel wipe), not a panel: the X/Z/X/I cycle below opened the bag
  # and the item menu mid-fight (live 08:03:45: "panel_advance Z step 2" one
  # frame after a basic attack). The result panel is the only panel that belongs
  # here and it carries WinTitle >= 200, which this keeps. Past 20 s the stall
  # ladder owns the frame, so the guard steps aside instead of hiding a wedge.
  if ($inBattle -and $hp -lt 0 -and $win -lt 200 -and $frozen -lt 20) {
    Start-Sleep -Milliseconds 200; continue
  }

  # --- three signals only: the map header means "field", a readable action
  # plate means "our turn in battle", everything else is a panel or a
  # transition. The MENANG! result panel has its own white title glyphs, so it
  # is advanced immediately (see $win below). For every other panel the keys
  # cycle X, Z, X, I, which guarantees that:
  #   - bag     : Z opens "PAKAI KE SIAPA?", the next X cancels it, I closes
  #               the bag - a potion is never spent;
  #   - dialog  : X cancels, Z on the cleared screen is harmless;
  #   - unknown : every screen gets a key within four steps.
  # The step counter must NOT depend on identical frames. The MENANG! panel
  # animates its BIT/EXP numbers, so invPct changes every frame; the old
  # "press Z on the 4th identical frame" rule therefore pressed only X,
  # forever, and the bot sat on the victory screen until the window changed.
  # A battle screen whose highlighted label reads 0 px is still a battle, which
  # $turnReady now decides with the gold frame measured on dark rows (see
  # $barFrame). The map header bleeds through that frame, so the old rule
  # "header = field" walked on the spot: live farm-190320, 19:17:07 -> 19:24:11
  # (7 min, zero log rows) standing on a finished battle that read map=955..1007,
  # plate=0, gold=134, hp=90 ds=5. One manual X then Z cleared it, which is what
  # this path does.
  if (-not $turnReady -and $map -lt 300 -and -not $wedged) {
    $unknown++
    # MENANG!/level-up is recognised by its white title glyphs (measured 534,
    # zero everywhere else). Z is the "lanjut" key there, so press it at once:
    # the result pages close in under a second instead of waiting for the
    # X, Z, X, I cycle.
    #
    # The result panel covers the party HUD, so on a real one HP cannot be read
    # (every MENANG row in farm-105820.log with win 534..543 reads hp=-1). The
    # 96 rows where HP was still readable were battle animations and pale
    # scenery that cleared the white-glyph threshold (win 200..2438), and each
    # one spent a Z press on a frame that had nothing to advance. Requiring an
    # unreadable HP bar keeps the fast path for the panel and drops the noise.
    # The bag also hides the HUD and puts white text ("USE ON WHOM?") in that
    # box, and it measured 245 there in farm-183137 - below the 534 of a result
    # page. v2.29 tried to keep the bag out with invPct, but that guard was
    # measured on the wrong map: at the GuSlinger/Central Park client (1103x724)
    # the bag reads inv=41 and the result page inv=44, so "invPct < 15" blocked
    # every MENANG (0 rows in farm-100013/farm-100404/farm-094349) and never
    # separated the bag at all. WinTitle does separate them on the same frames:
    # bag 213, result page 433..536 (Snow Mountain 524). The threshold is scaled
    # by sx^2 because it is a pixel count over a two-dimensional box.
    #
    # 450 ref-px (435 here) was too tight: the Patamon/Bearmon/Azumon party
    # drew the result page at 432 and the fast path missed it by three pixels.
    # 380 ref-px lands at 368 - still 44 above the widest bag (324) and 64
    # below the narrowest result page (432).
    if ($win -ge [int](380 * $sx * $sx) -and $hp -lt 0) {
      [F17]::Key($h, 0x5A, 0x2C, $false)
      "$ts,panel_advance,$hp,$ds,-,MENANG win=$win" | Add-Content $LogPath
      # The result panel is the end of the fight, not a frame inside it. Clear
      # the battle state here so the next clean frame is walked, not fought.
      $inBattle = $false; $skillIdx = 0; $skillMiss = 0; $prevDs = -1; $basicRun = 0; $probeWait = 3
      Start-Sleep -Milliseconds 450
      continue
    }
    $unkStep++
    $mod = $unkStep % 4
    if ($mod -eq 2) {
      [F17]::Key($h, 0x5A, 0x2C, $false)
      "$ts,panel_advance,$hp,$ds,-,Z step $unkStep" | Add-Content $LogPath
    } elseif ($mod -eq 0) {
      [F17]::Key($h, 0x49, 0x17, $false)
    } else {
      [F17]::Key($h, 0x58, 0x2D, $false)
    }
    Start-Sleep -Milliseconds 700
    continue
  }
  $unknown = 0; $unkStep = 0

  # --- field -------------------------------------------------------------
  # The map header bleeds into the battle HUD, so a single frame that shows one
  # is not proof of the field: while a turn is ready (plate lit) it is a fight.
  # Two clean frames in a row are required, which is what stops the bag from
  # being opened in the middle of a battle.
  if ($map -ge 300 -and -not $turnReady -and -not $wedged) { $fieldRuns++ } else { $fieldRuns = 0 }
  # A clean field frame is progress: HP and DS only move inside a battle, so
  # without this the freeze clock climbed for the whole walk and the chat
  # watchdog fired on a perfectly healthy floor.
  if ($fieldRuns -ge 1) { $turnAt = Get-Date; $stuckStage = 0 }
  # One clean field frame is not enough to call it the field (the map header
  # bleeds through the battle HUD), but it IS enough to stop treating the frame
  # as a battle. Falling through pressed X, six Rights and Z on the field, and
  # on a field frame with low HP that turned into a "flee" over nothing (fake
  # field, 10:13:55: battle_start, flee, then the walker). A real turn always
  # carries the action label, so no turn is missed by waiting one frame.
  if ($map -ge 300 -and -not $turnReady -and $fieldRuns -lt 2 -and -not $wedged) {
    Start-Sleep -Milliseconds 120; continue
  }
  if ($fieldRuns -ge 2) {
    if ($inBattle) {
      $inBattle = $false; $skillIdx = 0; $skillMiss = 0; $prevDs = -1; $basicRun = 0; $probeWait = 3
    }
    if ($hp -ge 0 -and $hp -lt $minHp) { $minHp = $hp }
    $sinceHeal = ((Get-Date) - $lastHeal).TotalSeconds
    $nowH = Get-Date
    $doHeal = $false
    if ($hp -ge 0 -and $sinceHeal -gt 20 -and $nowH -ge $healOffUntil) {
      if ($hp -lt $HealBelow) {
        # The read that triggered this may be one frame old: a death swap or a
        # panel transition can raise the party's HP between the read and the
        # bag opening, and the potion is then spent on a full digimon (Central
        # Park live 09:44:54, heal_noop 41 -> 41, one Super Charge wasted).
        # Spend nothing unless a fresh capture still reads below the line.
        #
        # One fresh capture is not enough on this client: a single frame can
        # misread the bar by tens of points (Central Park live 13 Dec 15:29:29
        # read hp=41 while the HUD printed "HP 3064/3292" = 93%), and each such
        # glitch bought a potion on a full party (heal rows 50 -> 76, 51 -> 76).
        # Two reads 400 ms apart must agree before the bag opens.
        $c0 = Cap $h
        if ($null -ne $c0) {
          $hp0 = ([F17]::HpDs($c0))[0]; $c0.Dispose()
          if ($hp0 -ge 0 -and $hp0 -lt $HealBelow) {
            Start-Sleep -Milliseconds 400
            $c1 = Cap $h
            if ($null -ne $c1) {
              $hp1 = ([F17]::HpDs($c1))[0]; $c1.Dispose()
              if ($hp1 -ge 0 -and $hp1 -lt $HealBelow) {
                $hp = [Math]::Min($hp0, $hp1); $doHeal = $true
              }
            }
          }
        }
      } elseif (($nowH - $lastPartyCheck).TotalSeconds -ge 60) {
        # The HUD only shows the lead digimon. When the lead is full green the
        # other two can still be yellow, so open the bag and let the
        # "PAKAI KE SIAPA?" list be the party health check. All rows full costs
        # no item (HEAL-SKIP) and happens at most once a minute.
        $lastPartyCheck = $nowH; $doHeal = $true
      }
    }
    if ($doHeal) {
      $before = $hp
      [F17]::Key($h, 0x49, 0x17, $false)
      Start-Sleep -Milliseconds 800
      $c = Cap $h
      $okInv = $false
      if ($null -ne $c) { $okInv = ([F17]::InvPct($c) -ge 15); $c.Dispose() }
      if (-not $okInv) {
        $healFails++
        "$ts,heal_fail,$before,$ds,-,inventory did not open" | Add-Content $LogPath
        "$ts HEAL-FAIL inventory did not open (hp=$before%)"
        $lastHeal = Get-Date; continue
      }
      # The bag remembers the last highlighted slot. 3Lure parks the cursor on
      # the Triple Lure cell while it works there, so point the cursor back at
      # slot 1 (the HP potion) before the heal Z. No key is sent when it already
      # sits on slot 1 - the normal case in plain FARM mode.
      $c0 = Cap $h
      if ($null -ne $c0) {
        $posH = [F17]::BagCursor($c0); $c0.Dispose()
        if ($posH -gt 0) {
          $endH = MoveBagCursor $h $posH 0
          "$ts,heal_cursor,$before,$ds,-,cursor $posH -> $endH" | Add-Content $LogPath
        }
      }
      # The Z above put the cursor on the first item; this Z is the game's
      # "pakai" over the partner list that appears with it (v2.25 moved this
      # step from Enter to Z; Enter is banned because it opens the free chat).
      #
      # Do NOT gate this on the "PAKAI KE SIAPA?" dialog being detected: the old
      # DialogWhite box only clipped the dialog's top edge, so real dialogs
      # measured as empty and every heal aborted before the apply key was sent.
      # The effect is the only honest gate - close the bag, read HP, and only if
      # nothing changed reopen and retry. Two attempts, at most two items spent.
      # One item per event. The retry that re-opened the bag and pressed use a
      # second time was meant for a "pakai" that never landed, but the bar
      # under-reads a low party, so almost every heal looked like a miss and paid
      # twice (Super Charge 110 -> 90 in one hour of testing). A missed use now
      # just logs a noop and pauses heal for 5 minutes.
      $end = -1
      $rowsDone = 0; $spent = 0; $usedList = $false
      for ($try = 0; $try -lt 1; $try++) {
        $useVk = @(0x5A, 0x2C)
        [F17]::Key($h, $useVk[0], $useVk[1], $false)
        Start-Sleep -Milliseconds 900
        # The first Z lifts the item out of the grid and opens the "PAKAI KE
        # SIAPA?" target list. v2.34: every listed digimon is healed to full,
        # not just the highlighted top one. Z applies one item (1000 HP) to
        # the highlighted row and the list stays open with the cursor where it
        # was; Down moves to the next row. HealState tells full HP (cur == max
        # glyphs) from a row that still needs more, and its pixel hash tells a
        # spent item from a Z the game ignored (stock empty), so the loop stops
        # instead of burning potions.
        $c = Cap $h
        if ($null -ne $c) {
          $dlg = [F17]::HealDialog($c)
          $st0 = @()
          foreach ($v in @([F17]::HealState($c))) { $st0 += [long]$v }
          $c.Dispose()
          if ($dlg -ge 90 -and $st0.Count -gt 0) {
            $usedList = $true
            $curRow = 0; $listAlive = $true
            for ($ri = 0; $ri -lt $st0.Count -and $listAlive; $ri++) {
              while ($curRow -lt $ri) {
                [F17]::Key($h, 0x28, 0x50, $true)
                Start-Sleep -Milliseconds 200
                $curRow++
              }
              $st = $st0[$ri] -band 3
              if ($st -eq 0 -or $st -eq 2) { continue }
              for ($j = 0; $j -lt 8; $j++) {
                $sigBefore = $st0[$ri] -shr 2
                [F17]::Key($h, $useVk[0], $useVk[1], $false)
                Start-Sleep -Milliseconds 950
                $spent++
                $c = Cap $h
                if ($null -eq $c) { $listAlive = $false; break }
                $st1 = @()
                foreach ($v in @([F17]::HealState($c))) { $st1 += [long]$v }
                $c.Dispose()
                if ($st1.Count -le $ri) { $listAlive = $false; break }
                $ns = $st1[$ri] -band 3
                if ($ns -eq 0) { $rowsDone++; $st0 = $st1; break }
                if ($ns -eq 2 -or (($st1[$ri] -shr 2) -eq $sigBefore)) { break }
                $st0 = $st1
              }
            }
          } elseif ($dlg -ge 90) {
            # List open but numbers unreadable: old single-row path.
            [F17]::Key($h, $useVk[0], $useVk[1], $false)
            Start-Sleep -Milliseconds 900
          } else {
            "$ts,heal_nodlg,$before,$ds,-,dlg=$dlg" | Add-Content $LogPath
          }
        }
        [void](CloseBag)
        # The HP bar can lag the confirm by a frame or two, so read six times
        # over ~4 s and keep the highest value. Three reads over 1.5 s were not
        # enough: Central Park live 15:45:16 spent a potion on a 3% lead, read
        # "3 -> 3", retried with a second potion and disabled heal for the run -
        # while the next minute read 71%. The bag count says the same thing:
        # Super Charge went 110 -> 90 across a handful of heal events, i.e. two
        # items per heal.
        for ($k = 0; $k -lt 6; $k++) {
          $c = Cap $h
          if ($null -ne $c) { $v = ([F17]::HpDs($c))[0]; if ($v -gt $end) { $end = $v }; $c.Dispose() }
          if ($end -gt $before) { break }
          Start-Sleep -Milliseconds 700
        }
        if ($end -gt $before) { break }
      }
      if ($rowsDone -gt 0 -or ($spent -gt 0 -and $end -gt $before)) {
        $heals++
        # The ring must forget the low reads: a full bar after a heal looks
        # exactly like a fresh lead, and the swap detector would report the
        # potion as a death.
        $hpWin.Clear()
        "$ts,heal,$before,$ds,-,hp_end=$end rows=$rowsDone spent=$spent list=$usedList" | Add-Content $LogPath
        "$ts HEAL $before% -> $end% (rows full=$rowsDone items=$spent)"
      } elseif ($usedList -and $spent -eq 0) {
        # The list was read and every row already showed cur == max: the low
        # HUD read was a glitch. Nothing was spent, so do not pause heal.
        "$ts HEAL-SKIP list shows all rows full (0 items used)"
      } else {
        $healFails++
        # Two items spent and the bar did not move: the bag's first slot is no
        # longer an HP potion for this party, or the "PAKAI KE SIAPA?" list
        # targets a full partner. Snow Mountain live 14:23:44 burned two Super
        # Charge (110 left in the bag) on a 16% lead that then died.
        #
        # A noop must not disable heal for the whole run: the bar under-reads a
        # low party (3% measured on a lead that read 71% a minute later), so one
        # bad verification would abandon healing for hours. Pause 5 minutes
        # instead - long enough to stop bleeding items, short enough to recover.
        $healOffUntil = (Get-Date).AddSeconds(300)
        "$ts,heal_noop,$before,$ds,-,hp_end=$end spent=$spent list=$usedList heal off 300s" | Add-Content $LogPath
        "$ts HEAL-NOOP $before% -> $end% (spent=$spent list=$usedList, heal paused 5 min)"
      }
      $lastHeal = Get-Date; continue
    }
    # --- Farming 3Lure: keep Triple Lure (1h) active ----------------------
    # Only with -Lure (never in -Fish). The top-centre duration timer is read
    # from the field frame first: while it is active the bag is never opened.
    # Two clean field frames without a timer are required, then the bag opens,
    # the timer is re-checked in its dimmed form under the bag overlay, the
    # Triple Lure icon is located anywhere in the 10x6 grid, the cursor is
    # walked onto that cell, the right-hand title+description panel is matched
    # against Triple Lure, and ONLY then is Z pressed exactly once. Any miss
    # closes the bag without Z and backs off so the bag is never spammed.
    if ($Lure -and -not $Fish) {
      $nowL = Get-Date
      $lTimer = $lureTimerNow
      if ($lTimer -ge 40) {
        $lureInactive = 0
      } elseif ($nowL -ge $lureReadyAt) {
        $lureInactive++
        if ($lureInactive -ge 2) {
          $lureInactive = 0
          $lureReadyAt = $nowL.AddSeconds(60)
          "$ts,lure_check,$hp,$ds,-,timer=$lTimer field -> open bag" | Add-Content $LogPath
          [F17]::Key($h, 0x49, 0x17, $false)
          Start-Sleep -Milliseconds 800
          $c = Cap $h
          $okBag = $false; $tBag = 0; $cell = @(-1,-1,9999); $curIdx = -1
          if ($null -ne $c) {
            $okBag = ([F17]::InvPct($c) -ge 15)
            $tBag = [F17]::LureTimer($c)
            if ($okBag) { $cell = [F17]::FindLure($c); $curIdx = [F17]::BagCursor($c) }
            $c.Dispose()
          }
          if (-not $okBag) {
            $lureFails++
            # Encounter/animation transitions ignore I for a moment; retry soon
            # instead of burning the 60 s gate on a transient screen.
            $lureReadyAt = $nowL.AddSeconds(5)
            "$ts,lure_fail,$hp,$ds,-,inventory did not open" | Add-Content $LogPath
            "$ts LURE-FAIL inventory did not open"
          } elseif ($tBag -ge 40) {
            # Timer was active after all (dimmed under the bag): never use.
            $lureSkips++
            "$ts,lure_skip,$hp,$ds,-,timer=$tBag active under bag -> close, no Z" | Add-Content $LogPath
            "$ts LURE timer masih aktif (n=$tBag) - tidak dipakai"
            [void](CloseBag)
          } elseif ($cell[0] -lt 0) {
            $lureFails++
            $lureReadyAt = $nowL.AddSeconds(300)
            "$ts,lure_missing,$hp,$ds,-,no Triple Lure icon (best=$($cell[2]))" | Add-Content $LogPath
            "$ts LURE-FAIL ikon Triple Lure tidak ditemukan di grid (best=$($cell[2])) - jeda 5 menit"
            [void](CloseBag)
          } elseif ($curIdx -lt 0) {
            $lureFails++
            $lureReadyAt = $nowL.AddSeconds(300)
            "$ts,lure_nocursor,$hp,$ds,-,selected slot border unreadable" | Add-Content $LogPath
            "$ts LURE-FAIL sorotan slot tas tidak terbaca - jeda 5 menit"
            [void](CloseBag)
          } else {
            $tr = [int]$cell[0]; $tc = [int]$cell[1]; $target = $tr * 10 + $tc
            $pos = MoveBagCursor $h $curIdx $target
            $verified = $false; $tm = -1; $dm = -1; $ti = 0; $di = 0
            if ($pos -eq $target) {
              $c2 = Cap $h
              if ($null -ne $c2) {
                $pos2 = [F17]::BagCursor($c2)
                $lp = [F17]::LurePanel($c2)
                $t2 = [F17]::LureTimer($c2)
                $c2.Dispose()
                $tm = $lp[1]; $dm = $lp[2]; $ti = $lp[3]; $di = $lp[4]
                $verified = ($pos2 -eq $target -and $lp[0] -eq 1 -and $t2 -lt 40)
              }
            }
            if ($verified) {
              [F17]::Key($h, 0x5A, 0x2C, $false)
              $lureUses++
              "$ts,lure_use,$hp,$ds,-,slot=$tr,$tc panel=ok title=$ti desc=$di" | Add-Content $LogPath
              "$ts LURE pakai Triple Lure slot r$tr c$tc (panel kanan cocok) - Z sekali"
              Start-Sleep -Milliseconds 900
            } else {
              $lureFails++
              $lureReadyAt = $nowL.AddSeconds(300)
              "$ts,lure_nopanel,$hp,$ds,-,pos=$pos target=$target title=$ti/$tm desc=$di/$dm" | Add-Content $LogPath
              "$ts LURE-SKIP panel kanan bukan Triple Lure (title=$ti/$tm desc=$di/$dm pos=$pos/$target) - tidak Z"
            }
            # Put the highlight back on slot 1 (HP potion) before closing, so
            # heal's Z never lands on the Triple Lure slot.
            $restored = $false
            $c3 = Cap $h
            if ($null -ne $c3) {
              $pos3 = [F17]::BagCursor($c3); $inv3 = [F17]::InvPct($c3); $c3.Dispose()
              if ($pos3 -ge 0 -and $inv3 -ge 15) {
                $endPos = MoveBagCursor $h $pos3 0
                $restored = ($endPos -eq 0)
              }
            }
            [void](CloseBag)
            if (-not $restored) {
              "$ts,lure_cursor,$hp,$ds,-,cursor not restored to slot 1" | Add-Content $LogPath
              "$ts LURE peringatan: kursor tas tidak kembali ke slot 1"
            }
            if ($verified) {
              Start-Sleep -Milliseconds 600
              $c4 = Cap $h
              if ($null -ne $c4) {
                $tv = [F17]::LureTimer($c4); $c4.Dispose()
                if ($tv -ge 40) {
                  "$ts,lure_ok,$hp,$ds,-,timer=$tv active" | Add-Content $LogPath
                  "$ts LURE aktif (timer n=$tv)"
                } else {
                  $lureReadyAt = (Get-Date).AddSeconds(300)
                  "$ts,lure_unconfirmed,$hp,$ds,-,timer=$tv after Z" | Add-Content $LogPath
                  "$ts LURE belum terlihat aktif setelah Z (timer n=$tv) - jeda 5 menit"
                }
              }
            }
          }
          continue
        }
      }
    }
    # --- Oasis: keep Repel (1 h) active and leave when casts run out -------
    if ($Oasis) {
      if ($oasisPhase -eq 0 -and $ojNow -ne $null -and $ojNow[0] -eq 1 -and $oasisLakeSig -eq 0) { $oasisLakeSig = [int]$ojNow[7] }
      $nowO = Get-Date
      $oRepelOn = ($lureTimerNow -ge 40)
      if ($oRepelOn) { $oasisRepelIdle = 0 }
      elseif ($nowO -ge $oasisRepelReadyAt -and ($fbar -eq $null -or $fbar[0] -eq 0)) {
        $oasisRepelIdle++
        if ($oasisRepelIdle -ge 2) {
          $oasisRepelIdle = 0
          $oasisRepelReadyAt = $nowO.AddSeconds(60)
          "$ts,oasis_repel_check,$hp,$ds,-,timer=$lureTimerNow field -> open bag" | Add-Content $LogPath
          [F17]::Key($h, 0x49, 0x17, $false)
          Start-Sleep -Milliseconds 800
          $c = Cap $h
          $okBag = $false; $tBag = 0; $cell = @(-1,-1,0); $curIdx = -1
          if ($null -ne $c) {
            $okBag = ([F17]::InvPct($c) -ge 15)
            $tBag = [F17]::LureTimer($c)
            if ($okBag) { $cell = [F17]::FindRepel($c); $curIdx = [F17]::BagCursor($c) }
            $c.Dispose()
          }
          if (-not $okBag) {
            $oasisRepelFails++; $oasisRepelReadyAt = $nowO.AddSeconds(5)
            "$ts,oasis_repel_fail,$hp,$ds,-,inventory did not open" | Add-Content $LogPath
          } elseif ($tBag -ge 40) {
            "$ts,oasis_repel_skip,$hp,$ds,-,timer=$tBag under bag" | Add-Content $LogPath
            [void](CloseBag)
          } elseif ($cell[0] -lt 0 -or $curIdx -lt 0) {
            $oasisRepelFails++; $oasisRepelReadyAt = $nowO.AddSeconds(300)
            "$ts,oasis_repel_missing,$hp,$ds,-,icon=$($cell -join '/') cursor=$curIdx" | Add-Content $LogPath
            "$ts OASIS-FAIL Repel tidak ditemukan di tas (best=$($cell[2])) - jeda 5 menit"
            [void](CloseBag)
          } else {
            $tr = [int]$cell[0]; $tc = [int]$cell[1]; $target = $tr * 10 + $tc
            $pos = MoveBagCursor $h $curIdx $target
            $verified = $false; $tm = -1; $dm = -1
            if ($pos -eq $target) {
              $c2 = Cap $h
              if ($null -ne $c2) {
                $pos2 = [F17]::BagCursor($c2); $rp = [F17]::RepelPanel($c2); $t2 = [F17]::LureTimer($c2)
                $c2.Dispose()
                $tm = $rp[1]; $dm = $rp[2]
                $verified = ($pos2 -eq $target -and $rp[0] -eq 1 -and $t2 -lt 40)
              }
            }
            if ($verified) {
              [F17]::Key($h, 0x5A, 0x2C, $false)
              $oasisRepelUses++
              "$ts,oasis_repel_use,$hp,$ds,-,slot=$tr,$tc panel=ok title=$tm desc=$dm" | Add-Content $LogPath
              "$ts OASIS pakai Repel slot r$tr c$tc - Z sekali"
              Start-Sleep -Milliseconds 900
            } else {
              $oasisRepelFails++; $oasisRepelReadyAt = $nowO.AddSeconds(300)
              "$ts,oasis_repel_nopanel,$hp,$ds,-,pos=$pos target=$target title=$tm desc=$dm" | Add-Content $LogPath
              "$ts OASIS-SKIP panel kanan bukan Repel - tidak Z"
            }
            $c3 = Cap $h
            if ($null -ne $c3) {
              $pos3 = [F17]::BagCursor($c3); $inv3 = [F17]::InvPct($c3); $c3.Dispose()
              if ($pos3 -ge 0 -and $inv3 -ge 15) { [void](MoveBagCursor $h $pos3 0) }
            }
            [void](CloseBag)
            if ($verified) {
              Start-Sleep -Milliseconds 600
              $c4 = Cap $h
              if ($null -ne $c4) {
                $tv = [F17]::LureTimer($c4); $c4.Dispose()
                if ($tv -ge 40) {
                  "$ts,oasis_repel_ok,$hp,$ds,-,timer=$tv active" | Add-Content $LogPath
                  "$ts OASIS Repel aktif (timer n=$tv)"
                } else {
                  "$ts,oasis_repel_unconfirmed,$hp,$ds,-,timer=$tv after Z" | Add-Content $LogPath
                  $oasisRepelReadyAt = (Get-Date).AddSeconds(300)
                }
              }
            }
          }
          continue
        }
      }
      # Navigation phases: 0 fishing, 1 walk to top map (143445 zoom-out),
      # 2 walk to oasis map (144524 zoom-in, no water), 3 walk to hook lake.
      if ($castsZeroNow -eq 1 -and $oasisPhase -eq 0) {
        $oasisPhase = 1; $oasisSteps = 0; $oasisSigSeen = 0; $oasisNavAt = Get-Date
        "$ts,oasis_casts0,$hp,$ds,-,casts habis -> jalan ke map atas" | Add-Content $LogPath
        "$ts OASIS Casts 0 - pindah ke map paling atas"
      }
      if ($oasisPhase -ne 0) {
        if (((Get-Date) - $oasisNavAt).TotalSeconds -gt 180) {
          "$ts,oasis_nav_timeout,$hp,$ds,-,phase=$oasisPhase steps=$oasisSteps -> resume fishing" | Add-Content $LogPath
          "$ts OASIS navigasi timeout - kembali mancing di posisi sekarang"
          $oasisPhase = 0; $oasisLakeSig = 0; $oasisNavAt = Get-Date
        } else {
          $osig = if ($ojNow -ne $null -and $ojNow[0] -eq 1) { [int]$ojNow[7] } else { 0 }
          $olake = if ($ojNow -ne $null -and $ojNow[0] -eq 1) { [int]$ojNow[3] } else { -1 }
          if ($osig -ne 0 -and $oasisLakeSig -ne 0 -and $osig -eq $oasisLakeSig -and $oasisPhase -eq 3) {
            "$ts,oasis_nav_lake,$hp,$ds,-,steps=$oasisSteps return to lake" | Add-Content $LogPath
            "$ts OASIS kembali ke danau oasis - lanjut mancing"
            $oasisPhase = 0; $oasisSigSeen = 0; $oasisNavAt = Get-Date
          } elseif ($osig -ne 0) {
            if ($osig -eq $oasisNearSig -and $olake -eq $oasisNearLake) { $oasisSigSeen++ } else { $oasisNearSig = $osig; $oasisNearLake = $olake; $oasisSigSeen = 1 }
            if ($oasisPhase -eq 1 -and $oasisSigSeen -ge 3 -and $oasisNearSig -ne $oasisLakeSig -and $oasisNearLake -gt 0) {
              $oasisPhase = 2; $oasisSigSeen = 0; $oasisSteps = 0
              "$ts,oasis_nav_top,$hp,$ds,-,sig=$osig lake=$olake reached top map" | Add-Content $LogPath
              "$ts OASIS sampai map paling atas - balik ke oasis"
            } elseif ($oasisPhase -eq 2 -and $oasisSigSeen -ge 3 -and $oasisNearLake -eq 0) {
              $oasisPhase = 3; $oasisSigSeen = 0; $oasisSteps = 0
              "$ts,oasis_nav_oasis,$hp,$ds,-,sig=$osig lake=$olake reached oasis map" | Add-Content $LogPath
              "$ts OASIS sampai map oasis - cari danau berkail"
            }
          }
          if ($oasisPhase -ne 0) {
            $odir = 0
            if ($ojNow -ne $null -and $ojNow[0] -eq 1) { $odir = [int]$ojNow[5] }
            if ($odir -eq 0) { $odir = 4 }
            $ovk = 0x28; $osc = 0x50
            if ($odir -eq 1) { $ovk = 0x25; $osc = 0x4B }
            elseif ($odir -eq 2) { $ovk = 0x26; $osc = 0x48 }
            elseif ($odir -eq 3) { $ovk = 0x27; $osc = 0x4D }
            [F17]::Key($h, $ovk, $osc, $true)
            $oasisSteps++
            if (($oasisSteps % 20) -eq 0) {
              "$ts,oasis_step,$hp,$ds,-,phase=$oasisPhase step=$oasisSteps dir=$odir" | Add-Content $LogPath
              "$ts OASIS jalan phase=$oasisPhase langkah=$oasisSteps arah=$odir"
            }
            Start-Sleep -Milliseconds 140
            continue
          }
        }
      }
    }
    # --- opportunistic fishing -------------------------------------------
    # Reached only when HP is safe (the heal block above returns first). While
    # the timing bar is up, reel; otherwise, if a fish bubble is present, cast.
    # The bar is a blue/green widget with a hollow cursor; the pixel between
    # the cursor rails is the zone under it: 1 green, 4 grey, 5 yellow are
    # catch zones (measured: green and yellow both start the battle), 2
    # lavender and 3 frame blue are misses. A zone at least 4 px wide is
    # required so the ~50 ms between capture and key press cannot drift the
    # centre off the zone. One press per bar, then wait for the bar to close.
    if ($null -ne $fbar) {
      $now = Get-Date
      if ($fbar[0] -eq 1) {
        if ($now -lt $reelWaitUntil) { Start-Sleep -Milliseconds 40; continue }
        if (($fbar[2] -eq 1 -or $fbar[2] -eq 4 -or $fbar[2] -eq 5) -and -not ($fbar[10] -le $fbar[9]) -and ($fbar[10] - $fbar[9]) -ge (4 * $sx) -and ($fbar[1] - $fbar[11]) -ge (55 * $sx)) {
          [F17]::Key($h, 0x20, 0x39, $false)
          $fishReels++
          "$ts,fish_reel,$hp,$ds,-,cursor=$($fbar[1]) zone=$($fbar[2]) run=$($fbar[9])..$($fbar[10]) bar=$($fbar[11])..$($fbar[12]) try=1" | Add-Content $LogPath
          "$ts FISH reel cursor=$($fbar[1]) zone=$($fbar[2]) run=$($fbar[9])..$($fbar[10]) try=1"
          $reelWaitUntil = $now.AddMilliseconds(900)
          # A hit closes the bar within ~1 s, a miss leaves it up for several
          # seconds. So stay on the bar and press again on the next zone it
          # offers (up to three tries) instead of waiting out the whole window:
          # that is what made two-press fish fail. Once the bar is gone the
          # guard is lifted at once, so the next cast or bar is not delayed.
          $tries = 1
          $pressAt = $now
          $nextTry = $now.AddMilliseconds(350)
          $closeBy = $now.AddMilliseconds(4000)
          while ((Get-Date) -lt $closeBy) {
            Start-Sleep -Milliseconds 50
            $c = Cap $h
            if ($null -eq $c) { continue }
            $fb2 = [F17]::FishBar($c)
            $c.Dispose()
            if ($fb2[0] -eq 0) {
              $closedMs = [int]((Get-Date) - $pressAt).TotalMilliseconds
              "$ts,fish_barclosed,$hp,$ds,-,tries=$tries ms=$closedMs" | Add-Content $LogPath
              break
            }
            $tNow = Get-Date
            if ($tries -lt 4 -and $tNow -ge $nextTry -and
                ($fb2[2] -eq 1 -or $fb2[2] -eq 4 -or $fb2[2] -eq 5) -and
                -not ($fb2[10] -le $fb2[9]) -and ($fb2[10] - $fb2[9]) -ge (4 * $sx) -and
                ($fb2[1] - $fb2[11]) -ge (55 * $sx)) {
              [F17]::Key($h, 0x20, 0x39, $false)
              $tries++; $fishReels++
              $ts2 = $tNow.ToString('HH:mm:ss')
              "$ts2,fish_reel,$hp,$ds,-,cursor=$($fb2[1]) zone=$($fb2[2]) run=$($fb2[9])..$($fb2[10]) bar=$($fb2[11])..$($fb2[12]) try=$tries" | Add-Content $LogPath
              "$ts2 FISH reel cursor=$($fb2[1]) zone=$($fb2[2]) run=$($fb2[9])..$($fb2[10]) try=$tries"
              $nextTry = $tNow.AddMilliseconds(350)
            }
          }
          # Allow a fresh cast ~2 s after the bar closes instead of waiting out
          # the 20 s cast guard: an escaped fish should not idle the bot.
          $castWaitUntil = (Get-Date).AddMilliseconds(2000)
          $reelWaitUntil = Get-Date
          continue
        }
        Start-Sleep -Milliseconds 30
        continue
      }
      if ($now -lt $reelWaitUntil) { Start-Sleep -Milliseconds 60; continue }
      if ($now -lt $castWaitUntil) {
        Start-Sleep -Milliseconds 80
        continue
      }
      if ($fscan[0] -ge $FishBubble -and ($now - $lastCast).TotalSeconds -gt 3) {
        [F17]::Key($h, 0x20, 0x39, $false)
        $fishCasts++; $lastCast = $now
        $castWaitUntil = $now.AddMilliseconds(20000)
        "$ts,fish_cast,$hp,$ds,-,bubble=$($fscan[0])" | Add-Content $LogPath
        "$ts FISH cast bubble=$($fscan[0])"
        Start-Sleep -Milliseconds 400
        continue
      }
      # Safety net: the hook icon can sit behind a HUD panel or another sprite,
      # so the bubble test may never fire even though the water is right there.
      # Away from water a Space press does nothing, so retry blind every 25 s
      # instead of printing "no hook" forever.
      if (($now - $lastCast).TotalSeconds -gt 25) {
        [F17]::Key($h, 0x20, 0x39, $false)
        $fishCasts++; $lastCast = $now
        $castWaitUntil = $now.AddMilliseconds(20000)
        "$ts,fish_cast,$hp,$ds,-,bubble=0 blind retry" | Add-Content $LogPath
        "$ts FISH cast (hook icon hidden - blind retry)"
        Start-Sleep -Milliseconds 400
        continue
      }
    }

    # In fish mode the player stands on a fishing spot, and the hook only
    # appears while they are near the water. Do not walk at all: even a short
    # W/S nudge drifts the character off a narrow water edge and the hook
    # disappears for the rest of the session. Stand still and poll.
    if ($Fish) {
      if (((Get-Date) - $lastStep).TotalSeconds -gt 60) {
        "$ts FISH no hook (stand at the water edge until the hook icon shows)" | Add-Content $LogPath
        "$ts FISH no hook - stand at the water edge"
        $lastStep = Get-Date
      }
      Start-Sleep -Milliseconds 150; continue
    }
    # One short tap per iteration; $dirs is ordered W,S,A,D so each tap is
    # immediately undone by the next one. Net drift stays inside ~1 step, which
    # is what the farm wants: the character stays where it was parked and every
    # step can roll an encounter.
    #
    # Walking free was tried and reverted: after 45 s without a battle the taps
    # became 1.2 s holds, and over 6 minutes in "AMATERASU CITY" the bot only
    # moved itself further from the exit door (4 langkah -> 9 langkah) with zero
    # battles, while the same bot on a door in the inn could not cross it either.
    # Blind walking cannot navigate back to a field, so the run says so instead
    # of burning six more minutes: the message repeats every 2 minutes.
    $idleSec = ((Get-Date) - $lastBattleAt).TotalSeconds
    if ($idleSec -gt 120 -and $idleSec - $wanderLogAt -gt 120) {
      "$ts,no_battle,$hp,$ds,-,no battle for $([int]$idleSec) s - park the character on a field with encounters" | Add-Content $LogPath
      "$ts NO BATTLE for $([int]$idleSec) s - jitter only rolls an encounter on a field; park the character there"
      $wanderLogAt = $idleSec
    }
    $d = $dirs[$di % 2]; $di++
    [F17]::Hold($h, $d[0], $d[1], $StepMs)
    $walks++
    Start-Sleep -Milliseconds 90; continue
  }

  # --- battle turn -------------------------------------------------------
  if (-not $inBattle) {
    # First sight of the bar: let the turn UI finish drawing before deciding.
    Start-Sleep -Milliseconds 1200
    $c = Cap $h
    $lastEnemyHp = -1
    if ($null -ne $c) {
      $hd0 = [F17]::HpDs($c); $p0 = [F17]::Plate($c); $eB = [F17]::EnemyHp($c); $c.Dispose()
      if ($eB -gt 0) { $lastEnemyHp = $eB }
      "$ts,battle_start,$($hd0[0]),$($hd0[1]),$($p0[1]),settled" | Add-Content $LogPath
      "$ts BATTLE start hp=$($hd0[0])% ds=$($hd0[1])% plate=$($p0[1])"
      # The action bar always measures 61 ref-px at slot 1 (measured on every
      # battle in the overnight logs). A much wider tan run in that band is a
      # story dialog or the item popup drawn over a battle-looking frame; if the
      # bot sends a battle command into it the menu keys land in the wrong
      # place, so let the panel cycle clear it first.
      #
      # Width alone is not enough. That band carries the name of whatever the
      # cursor is on, so a long skill label ("Shining V Force 199 DS") measures
      # 163 px on a turn that is perfectly alive. farm-142116 spent 19 turns in
      # this gate - battle_start, panel_advance, battle_start ... - with hp=51 %
      # readable every frame and not one attack sent, and the frozen clock never
      # ran because each pass cleared $inBattle. A real result panel always has
      # an unreadable HP bar (v2.14 measured hp=-1 on every one), so the wide
      # plate is only a panel when the HP bar is gone too.
      if ($p0[1] -gt 130 -and $hd0[0] -lt 0) {
        [F17]::Key($h, 0x5A, 0x2C, $false)
        "$ts,panel_advance,$($hd0[0]),$($hd0[1]),$($p0[1]),wide plate -> panel cycle" | Add-Content $LogPath
        "$ts PANEL wide plate $($p0[1]) - advancing instead of attacking"
        $inBattle = $false
        Start-Sleep -Milliseconds 400
        continue
      }
    }
    $inBattle = $true
    $lastBattleAt = Get-Date
    $fledThisBattle = $false
    $fleeTries = 0
    $hpWin.Clear()
    $turnAt = Get-Date; $stuckStage = 0; $turnKey = ""
    # A new fight starts at the top of the ladder: strongest skill first, and the
    # learned costs are dropped because the bar is a percentage of whichever
    # partner is out - a 45 % cast on a small pool is 10 % on a big one.
    $skillIdx = 0; $skillMiss = 0; $prevDs = -1; $basicRun = 0; $probeWait = 3
    $slotCost = @{}
    $targetTries = 0
  }

  # A dialog drawn over the battle hides the action-bar label, so the plate
  # collapses to 1-3 ref-px while the hint row above it stays lit - that is the
  # signature of a pending confirm ("attack whom?", "run away?"). The old loop
  # began every turn with X, which cancelled that dialog, so the same attack was
  # re-issued, cancelled, re-issued: 19652 turns in one battle with HP and DS
  # frozen. Confirm the dialog instead of cancelling it. A real action bar also
  # reads narrow (20, 30) before its label settles, so the test needs the full
  # 1..3 collapse AND four seconds without any change.
  # The plate width jitters between frames on one unchanged screen (measured
  # 122, 112, 101, 132 within seven seconds), so keying the freeze timer on it
  # reset $frozen before the 20 s rung ever fired: farm-092849 sat frozen at
  # 84/64 for 92 s with zero stall rows. HP and DS only move when a turn really
  # resolves, which is exactly what this timer must watch. (The clock itself is
  # taken once, before the panel path - see the freeze clock above.)
  #
  # Past 20 s the ladder below takes over: a confirm dialog that ignores three
  # levels of Z/2 is wedged, not pending, and the ladder presses key sets
  # Confirm never sends (Left, Right, Esc cycle, re-settle).
  if ($r -ge 1 -and $r -le 3 -and $frozen -ge 4 -and $frozen -lt 20) {
    if ($invPct -ge 15) {
      # The bag, not a dialog: X closes its submenu, I closes the bag itself.
      [F17]::Key($h, 0x58, 0x2D, $false); Start-Sleep -Milliseconds 350
      [F17]::Key($h, 0x49, 0x17, $false); Start-Sleep -Milliseconds 450
      "$ts,panel_advance,$hp,$ds,$r,bag over battle -> close" | Add-Content $LogPath
      "$ts PANEL bag over battle (invPct=$invPct) - closing"
      $turnKey = ""; continue
    }
    # Same reason as the stall flush: a status dialog may ignore Z. Climb the
    # confirm ladder instead of posting the same rejected key forever.
    $dialogTries++
    $level = 1
    if ($dialogTries -ge 3) { $level = 2 }
    if ($dialogTries -ge 5) { $level = 3 }
    Confirm $h $level
    "$ts,confirm,$hp,$ds,$r,dialog confirm try $dialogTries level $level" | Add-Content $LogPath
    "$ts CONFIRM label hidden (r=$r) try=$dialogTries level=$level"
    # $turnKey is left as it is on purpose: clearing it made the block above
    # reset $dialogTries every pass, so the ladder never climbed past level 1
    # and the bot posted the same ignored Z once every four seconds forever.
    continue
  }
  $confirmTries = 0
  $dialogTries = 0

  # Nothing about the frame has changed since the last command: this is the
  # signature of a soft-locked turn (partner idle). Escalate through actions
  # that differ from the one that got ignored. The timer is real seconds, not a
  # turn count: a turn count fired the whole ladder in nine seconds when the
  # game simply needed three seconds per animation, and the "fix" then swapped a
  # perfectly healthy digimon out of the fight.
  # The ladder must never run out. It used to stop after the 80 s panel cycle, and
  # every later pass then fell straight through to the attack ladder: farm-152029
  # shows 3820 "basic" rows between 17:15 and 18:31 with hp=29 ds=4 unchanged,
  # and the user's screenshot caught the cursor parked on "Tukar" - each X
  # cancelled the swap list the previous Z had opened, so no turn ever resolved
  # and 76 minutes of the run went nowhere. One rung per 20 s, unbounded, and
  # each rung presses a key set the previous one did not: a screen that drops Z
  # gets the digit 2 and a second Z, a parked cursor gets Left, a bag or menu gets
  # X and I. (Enter is not part of any rung: it opens the free chat - v2.26.)
  # Rung numbers are the frozen seconds / 20, so 20 -> flush, 40 -> Kabur,
  # 60 -> Left + Z (a skill stuck in target mode), 80 -> panel, 180 -> cycle.
  $rung = [int][Math]::Floor($frozen / 20)
  if ($frozen -ge 20 -and $rung -gt $stuckStage) {
    if ($rung -eq 1) {
      $stuckStage = 1
      # Nothing has changed for twenty seconds, so first make sure the game is
      # not holding a phantom key down (see KeyUp). This costs no game action.
      foreach ($k in @(@(0x58,0x2D),@(0x5A,0x2C),@(0x49,0x17),@(0x27,0x4D),@(0x57,0x11),@(0x41,0x1E),@(0x53,0x1F),@(0x44,0x20),@(0x20,0x39))) {
        [F17]::KeyUp($h, $k[0], $k[1])
      }
      Start-Sleep -Milliseconds 300
      # Level 3 posts Z, the digit 2 and Z again: the hint row writes "2/Enter"
      # but Z is the key that lands, while a status dialog ("bisu"/silenced
      # skill) or a panel can drop either one, so try both.
      Confirm $h 3
      "$ts,stuck_flush,$hp,$ds,$r,no change for $frozen s" | Add-Content $LogPath
      "$ts STUCK ${frozen}s frozen (hp=$hp% ds=$ds% r=$r) -> key release + Z + 2"
      # Do NOT clear $turnKey here. Clearing it restarted the clock, so the 20 s
      # rung repeated forever and the later rungs never ran: farm-082929 shows
      # 31 stuck_flush rows and zero stuck_tukar/stuck_kabur in eleven minutes.
      continue
    }
    if ($rung -eq 2) {
      # 40 s frozen used to send "Tukar digimon": X, four Rights, Z, confirm. That
      # sequence did not swap partners on the live client - it DEVOLVED the active
      # digimon, and a devolved partner has a shorter moveset, so every later turn
      # fell through the ladder to the basic attack. A destructive command found
      # by counting menu slots is not worth the soft-lock it was meant to clear,
      # so 40 s frozen goes straight to Kabur: a stuck battle earns nothing and
      # holds the whole run. The stage stops at 2 (not 3) so the 60 s rung can
      # still run: a Kabur attempt that lands on a skill sub-menu leaves the
      # same wedge and needs the Left rung.
      $stuckStage = 2
      # Walk to the last slot (Kabur) by its highlighted border instead of
      # assuming six Rights from slot 1: a 9-slot bar needs eight and a parked
      # cursor made the old fixed count land on devolve/Tukar.
      $kbs = GetBarSel $h
      $kSel = 0
      if ($kbs[1] -ge 2) { $kSel = MoveBarTo $h $kbs[1] $kbs[1] $kbs[0] }
      if ($kSel -eq $kbs[1] -and $kSel -ge 2) {
        [F17]::Key($h, 0x5A, 0x2C, $false)
        Start-Sleep -Milliseconds 1200
        Confirm $h 3
      }
      "$ts,stuck_kabur,$hp,$ds,$r,no change for $frozen s sel=$kSel/$($kbs[1])" | Add-Content $LogPath
      "$ts STUCK ${frozen}s frozen -> Kabur sel=$kSel/$($kbs[1])"
      continue
    }
    if ($rung -eq 3) {
      # A skill stuck in target-selection mode survived every other rung: the
      # command bar keeps "Battle Tomahawk 71 DS" highlighted while DS is empty,
      # X only cancels the target prompt and the next Z opens it again, so the
      # cursor never returns to Serang. GuSlinger live 10:18:51..10:21:40 logged
      # 43 basic rows at hp=18 ds=1 e=0 and flush/kabur/panel all failed; one
      # Left moved the cursor to "Serang" and Z landed 3605 damage on that same
      # frame. Never send Left blind here: on slot 1 it wraps to the last slot
      # (Kabur). X cancels the target prompt, then the highlight is read and the
      # cursor walked to slot 1 only when the bar is readable.
      $stuckStage = 3
      [F17]::Key($h, 0x58, 0x2D, $false)
      Start-Sleep -Milliseconds 250
      $ls = GetBarSel $h
      $lSel = 0
      if ($ls[1] -ge 2) { $lSel = MoveBarTo $h 1 $ls[1] $ls[0] }
      if ($lSel -eq 1) {
        [F17]::Key($h, 0x5A, 0x2C, $false)
        Start-Sleep -Milliseconds 900
      }
      "$ts,stuck_left,$hp,$ds,$r,no change for $frozen s -> X, slot 1 sel=$lSel/$($ls[1]) + Z" | Add-Content $LogPath
      "$ts STUCK ${frozen}s frozen -> X + slot 1 (Serang) sel=$lSel/$($ls[1]) + Z"
      continue
    }
    if ($rung -eq 4) {
      # Treat it as a panel that merely looks like a battle and run the full key
      # cycle. Nothing here can confirm a dialog twice (every Z is preceded by an
      # X), so this cannot spend an item or re-open a menu.
      $stuckStage = 4
      [F17]::Key($h, 0x58, 0x2D, $false); Start-Sleep -Milliseconds 400
      [F17]::Key($h, 0x49, 0x17, $false); Start-Sleep -Milliseconds 400
      [F17]::Key($h, 0x58, 0x2D, $false); Start-Sleep -Milliseconds 400
      Confirm $h 3
      "$ts,stuck_panel,$hp,$ds,$r,no change for $frozen s" | Add-Content $LogPath
      "$ts STUCK ${frozen}s frozen -> panel key cycle"
      continue
    }
    if ($rung % 9 -eq 0) {
      # Every few minutes, throw the frame away and re-settle it: the first-sight
      # path sleeps 1.2 s, re-reads HP/DS/plate and starts the turn over from a
      # clean clock. A fresh process freed this exact screen on the live client,
      # so re-entering is a real recovery and not just a counter reset.
      $inBattle = $false; $turnKey = ""; $stuckStage = 0
      "$ts,stuck_reset,$hp,$ds,$r,no change for $frozen s rung $rung" | Add-Content $LogPath
      "$ts STUCK ${frozen}s frozen -> re-entry settle"
      continue
    }
    # Past the 80 s panel cycle: rotate one X + one key that the rungs above have
    # not used yet, then Z. Left walks a cursor parked on a command back toward
    # slot 1; the digit 2 in m=2 is the dialog alternative; Right moves it
    # forward. Enter is banned in v2.26 (it opened the free chat and swallowed
    # every later key); Z is the key that confirms on this client.
    $stuckStage = $rung
    $m = $rung % 4
    [F17]::Key($h, 0x58, 0x2D, $false); Start-Sleep -Milliseconds 300
    if ($m -eq 0) { [F17]::Key($h, 0x25, 0x4B, $true); Start-Sleep -Milliseconds 250 }
    elseif ($m -eq 1) { [F17]::Key($h, 0x5A, 0x2C, $false); Start-Sleep -Milliseconds 350 }
    elseif ($m -eq 2) { [F17]::Key($h, 0x32, 0x03, $false); Start-Sleep -Milliseconds 350 }
    else { [F17]::Key($h, 0x27, 0x4D, $true); Start-Sleep -Milliseconds 250 }
    [F17]::Key($h, 0x5A, 0x2C, $false)
    Start-Sleep -Milliseconds 900
    "$ts,stuck_cycle,$hp,$ds,$r,no change for $frozen s rung $rung" | Add-Content $LogPath
    "$ts STUCK ${frozen}s frozen -> cycle $m"
    continue
  }
  # Past the Kabur rung the client is wedged: the attack ladder is exactly the
  # sequence the freeze is swallowing, so sending it again only burns the run
  # (45 basics in 130 s of a frozen sandbox frame). Wait for the next rung
  # instead. A turn that really resolved clears $turnKey and drops the stage.
  if ($stuckStage -ge 2) { Start-Sleep -Milliseconds 700; continue }

  if ($hp -ge 0 -and $hp -lt $minHp) { $minHp = $hp }

  # Critical HP: leave the fight instead of losing a digimon. A death costs BIT
  # and swaps in the next digimon, so fleeing is always the cheaper outcome.
  # Kabur is the last slot (7 on a 7-slot bar, 9 on a 9-slot bar); MoveBarTo
  # walks there by the highlighted border and never wraps past the ends.
  #
  # A failed flee does not end the battle: the client shows "gagal kabur!" and
  # the next turn still offers the command bar (GuSlinger live 10:06:00, banner
  # "Seraphimon gagal kabur!", hp 13 -> 2 -> swap). The flag was final, so the
  # bot attacked at 2% HP until the digimon died. Re-arm it while HP is still
  # critical, with a 3 s cooldown and a 4-attempt budget so a wedged frame
  # cannot spin on the flee rung.
  $plesioFlee = ($Oasis -and $plesioNow -eq 1)
  if ($fledThisBattle -and (
        ($hp -ge 0 -and $hp -lt $FleeBelow -and $fleeTries -lt 4) -or
        ($plesioFlee -and $fleeTries -lt 8)) -and ((Get-Date) - $fleeAt).TotalSeconds -ge 3) {
    $fledThisBattle = $false
  }
  # A second read is required so a one-frame bar glitch cannot spend a turn on
  # flee (live 08:03:48, hp=12 on a party at 82%; Central Park 15:29:29 read 41
  # on a 93% bar). $hpLowRuns counts lows inside a six-frame ring, so "two lows"
  # means two frames, not two consecutive ones - which is what the Snow Mountain
  # death needed: 14:23:44 read a 16% lead and the next battle at 14:24:28 found
  # it gone (16 -> 97 swap). A critical single read is NOT enough: that same
  # glitch would flee a healthy fight.
  if ((($hp -ge 0 -and $hp -lt $FleeBelow -and $hpLowRuns -ge 2) -or $plesioFlee) -and -not $fledThisBattle) {
    if ($plesioFlee) { $oasisFlees++ }
    $fledThisBattle = $true
    $fleeAt = Get-Date
    $fleeTries++
    $fbs = GetBarSel $h
    $fN = $fbs[1]
    $fSel = 0
    if ($fN -ge 2) { $fSel = MoveBarTo $h $fN $fN $fbs[0] }
    if ($fSel -eq $fN -and $fSel -ge 2) {
      [F17]::Key($h, 0x5A, 0x2C, $false)
      Start-Sleep -Milliseconds 1200
      # Some battles ask "run away?" first; a second Z confirms it.
      $c = Cap $h
      if ($null -ne $c) { $p = [F17]::Plate($c); $c.Dispose()
        if ($p[1] -gt 0) { [F17]::Key($h, 0x5A, 0x2C, $false); Start-Sleep -Milliseconds 900 } }
    }
    "$ts,flee,$hp,$ds,-,hp=$hp plesio=$plesioFlee try=$fleeTries sel=$fSel/$fN" | Add-Content $LogPath
    "$ts FLEE hp=$hp% plesio=$plesioFlee (try $fleeTries) sel=$fSel/$fN"
    continue
  }
  # One low read may be a hit flash (live 08:03:48: hp=12 on a party at 82%);
  # two are the truth. Until the second arrives, spend no turn: attacking at
  # 23% and then fleeing wastes the very HP the flee is trying to protect.
  if ($hp -ge 0 -and $hp -lt $FleeBelow -and $hpLowRuns -lt 2 -and -not $fledThisBattle) {
    Start-Sleep -Milliseconds 400
    continue
  }

  # Target priority: with more than one enemy, the hint above Attack/skill
  # shows red "Disadvantage" or green "Advantage" for the selected target.
  # Red starts a target cycle: Down switches to the next enemy until green is
  # drawn (or every other enemy was tried, so a fight with no advantage can
  # still attack normally). $targetTries is reset on green and after each attack.
  if ($enemyN -le 1) {
    $targetTries = 0
  } elseif ($turnReady) {
    if ($adv -eq 2) { $targetTries = 0 }
    elseif ($adv -eq 1 -or $targetTries -gt 0) {
      if ($targetTries -lt ($enemyN - 1)) {
        $targetTries++
        [F17]::Key($h, 0x28, 0x50, $true)
        "$ts,target_switch,$hp,$ds,$enemyN,adv=$adv try=$targetTries/$($enemyN - 1)" | Add-Content $LogPath
        "$ts TARGET adv=$adv -> Down try=$targetTries/$($enemyN - 1)"
        Start-Sleep -Milliseconds 350
        continue
      }
    }
  }

  # Choose the action. Read HP/DS first (above), then walk the skill ladder.
  # HP below the save line means the fight must be survivable without spending
  # DS, so basic attack only and heal after the battle.
  #
  # The ladder starts at the strongest slot and drops one rung to the LEFT after
  # -SkillTries dead turns (see the DS-delta check below); the basic attack is
  # the last rung because it is the only action a silenced (bisu) partner can
  # still use. $ds is a percentage of the digimon's own max DS, so the rungs only
  # carry a floor (5 %), not the exact cost: the DS-drop check below is what tells
  # a fired skill from a greyed one.
  # A rising DS bar means the pool refilled, so the ladder restarts at the top.
  if ($ds -ge 0 -and $prevDs -ge 0 -and $ds -gt $prevDs) {
    $skillIdx = 0; $skillMiss = 0; $basicRun = 0
  }
  $prevDs = $ds
  $want = 1
  if ($silent) {
    # Silenced/bisu: never retry or shift the skill ladder, just basic attack.
    # Reset the ladder so the top skill is tried again as soon as icons light.
    $skillIdx = 0; $skillMiss = 0; $basicRun = 0
  } elseif ($hp -ge 0 -and $hp -lt $SaveDsBelow) {
    $want = 1
  } else {
    while ($skillIdx -lt $skillList.Count) {
      # The real cost is learned from the first successful cast of that slot, so
      # a near-dry bar stops re-trying a skill it cannot pay for (the game greys
      # it out and the press costs a turn). Until then the 5 % floor applies.
      $rungSlot = $skillList[$skillIdx].Slot
      $need = $skillList[$skillIdx].MinDs
      if ($slotCost.ContainsKey($rungSlot)) { $need = $slotCost[$rungSlot] }
      # An unreadable DS bar (-1) must not silently drop to a basic attack.
      if ($ds -lt 0 -or $ds -ge $need) {
        $want = $rungSlot
        break
      }
      $skillIdx++; $skillMiss = 0
    }
  }

  # Slot selection by reading the highlighted border, not by resetting with X
  # and counting Rights. On a refused skill (empty DS) X did not return the
  # parked cursor to slot 1: each new turn's X + Right count then walked two
  # slots right into devolve (portrait), Tukar and finally Kabur. Now the cursor
  # walks one step toward $want, Left while it is right of the target and Right
  # only inside the skill zone; slot 1 is a hard stop before Left's wrap.
  $nSkillSlots = if ($barN -gt 0) { [Math]::Max(1, $barN - 4) } else { 0 }
  if ($nSkillSlots -gt 0 -and $want -gt $nSkillSlots) { $want = $nSkillSlots }
  $selNow = MoveBarTo $h $want $barN $barSel
  if ($selNow -ne $want) {
    "$ts,bar_unread,$hp,$ds,$want,sel=$barSel n=$barN -> no Z" | Add-Content $LogPath
    Start-Sleep -Milliseconds 350
    continue
  }
  # Confirm the turn with Z. Tested live on the same command bar: a bare '2'
  # (the hint row's "2/Enter confirm") left the Run command waiting and the next
  # Z ended the battle, so Z is the key that lands. Enter is banned because it
  # opens the free chat and keeps keyboard focus (see AGENTS.md).
  [F17]::Key($h, 0x5A, 0x2C, $false)
  $turn++
  $targetTries = 0
  $e0 = if ($lastEnemyHp -gt 0) { $lastEnemyHp } else { $eHp }
  Start-Sleep -Milliseconds 750

  $c = Cap $h
  $ds2 = -1; $hp2 = -1
  $eHp2 = -1
  if ($null -ne $c) { $hd2 = [F17]::HpDs($c); $ds2 = $hd2[1]; $hp2 = $hd2[0]; $eHp2 = [F17]::EnemyHp($c); $c.Dispose() }
  # The DS bar is not redrawn the instant Z lands: a skill animation runs for a
  # couple of seconds before the cost is drawn. One read at 750 ms logged "slot 3
  # gave no DS drop" on turns where the cost had simply not appeared yet, and two
  # of those in a row dropped the ladder to the basic attack for the rest of the
  # fight (farm-122717: 8 basics in a row at ds=85 %, and the v2.15 log in the
  # report shows the same pattern). A skill read gets later looks ~1 s apart and
  # the later value wins.
  #
  # The DS read alone still misses casts on some frames (farm-093143: 09:32:13
  # and 09:32:16 VBreath showed ds 82 -> 82 twice, shifted the ladder, yet the
  # same slot dropped 82 -> 68 at 09:32:47). A cast that lands also lowers the
  # enemy HP fill, so an enemy-HP drop counts as a fired skill and keeps the
  # ladder on that rung; a truly refused skill (silenced, greyed, no target)
  # moves neither bar. The learned cost is only recorded from a real DS drop.
  $dsDropped = ($ds2 -ge 0 -and $ds2 -lt $ds)
  $enemyHit = ($e0 -gt 0 -and $eHp2 -gt 0 -and $eHp2 -lt $e0)
  for ($try = 0; $try -lt 2 -and $want -gt 1 -and -not $dsDropped -and -not $enemyHit; $try++) {
    Start-Sleep -Milliseconds 950
    $c = Cap $h
    if ($null -ne $c) {
      $hd3 = [F17]::HpDs($c)
      if ($hd3[1] -ge 0) { $ds2 = $hd3[1] }
      if ($hd3[0] -ge 0) { $hp2 = $hd3[0] }
      $e3 = [F17]::EnemyHp($c)
      if ($e3 -gt 0) { $eHp2 = $e3 }
      $c.Dispose()
    }
    $dsDropped = ($ds2 -ge 0 -and $ds2 -lt $ds)
    $enemyHit = ($e0 -gt 0 -and $eHp2 -gt 0 -and $eHp2 -lt $e0)
  }
  if ($eHp2 -gt 0) { $lastEnemyHp = $eHp2 }
  if ($want -eq 1) {
    $basics++
    $basicRun++
    # The bottom rung is the basic attack, which is also what a silenced partner
    # is forced onto. Silence wears off, so the top rung has to be probed again -
    # otherwise one status effect would cost every skill for the rest of the
    # fight. The first probe comes after 3 basics (~9 s); a probe that proves
    # nothing doubles the wait up to 24, because a devolved digimon never gets
    # those slots back and re-probing it every 3 turns only costs turns.
    if (-not $silent -and $basicRun -ge $probeWait -and $skillIdx -ge $skillList.Count) {
      $skillIdx = 0; $skillMiss = 0; $basicRun = 0
      "$ts,skill_reprobe,$hp,$ds,$want,$probeWait basics in a row r=$r" | Add-Content $LogPath
      "$ts SKILL re-probing slot $($skillList[0].Slot) after $probeWait basics"
      $probeWait = [Math]::Min($probeWait * 2, 24)
    }
  } else { $basicRun = 0 }
  if ($want -gt 1 -and ($dsDropped -or $enemyHit)) {
    $skillFired++; $skillMiss = 0; $probeWait = 3
    if ($dsDropped) { $slotCost[$want] = [Math]::Max($ds - $ds2, 1) }
  }
  if ($want -gt 1 -and -not $dsDropped -and -not $enemyHit) {
    # One ambiguous read is normal: the cost may not be drawn yet 750 ms after
    # the press. After -SkillTries dead turns the slot is greyed out, has no
    # target, or the partner is silenced - all three want the next rung, never
    # the same slot again.
    $skillMiss++
    $skillNotfound++
    if ($skillMiss -ge $SkillTries) {
      $skillIdx++; $skillMiss = 0
      $nextSlot = if ($skillIdx -lt $skillList.Count) { $skillList[$skillIdx].Slot } else { 1 }
      "$ts,skill_shift,$hp,$ds,$nextSlot,slot $want gave no DS drop r=$r gold=$($gold[0])" | Add-Content $LogPath
      "$ts SKILL slot $want gave no DS drop $SkillTries times - next slot $nextSlot"
    }
  }
  $kind = switch ($want) { 1 { "basic" } 2 { "HammerPunch" } 3 { "VBreath" } default { "?" } }
  $silentTag = if ($silent) { " silent=1" } else { "" }
  "$ts,$kind,$hp,$ds,$want,hp2=$hp2 ds2=$ds2 e=$eHp2 r=$r gold=$($gold[0]) sel=$selNow/$barN$silentTag" | Add-Content $LogPath
  "$ts $kind hp=$hp% ds=$ds slot=$want sel=$selNow/$barN -> hp2=$hp2 ds2=$ds2 ehp=$eHp2$silentTag"
}

"done ver=$BotVersion window=${w0}px basic_actions=$basics skill_fired=$skillFired skill_fallback=$skillNotfound heals=$heals heal_failed=$healFails unknown_screens=$unknown min_hp=$minHp field_walks=$walks fish_casts=$fishCasts fish_reels=$fishReels lure_uses=$lureUses lure_fails=$lureFails lure_skips=$lureSkips"
