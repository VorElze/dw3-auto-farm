param(
  [int]$Seconds = 600,
  [string]$LogPath = (Join-Path ([System.IO.Path]::GetTempPath()) "farm.log"),
  [string]$Probe = "",
  [int]$ForceW = 0,
  [int]$ForceH = 0,
  [double]$HealBelow = 55,
  [double]$SaveDsBelow = 45
)
$ErrorActionPreference = "Stop"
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
  public static double Sx(Bitmap b) { return b.Width / (double)REF_W; }

  public static IntPtr Find(string t0) {
    IntPtr f=IntPtr.Zero;
    EnumWindows((h,p)=>{ var t=new StringBuilder(256); GetWindowText(h,t,256);
      if (t.ToString()==t0 && IsWindowVisible(h)) { f=h; return false; } return true; }, IntPtr.Zero);
    return f;
  }
  public static Bitmap Cap(IntPtr h) {
    RECT r; GetWindowRect(h, out r);
    int w=r.R-r.L, hh=r.B-r.T;
    if (w<200||hh<200) return null;
    var b=new Bitmap(w,hh);
    using (var g=Graphics.FromImage(b)) { IntPtr dc=g.GetHdc(); PrintWindow(h,dc,2); g.ReleaseHdc(dc); }
    CB = ContentBottom(b);
    return b;
  }
  public static void Prepare(Bitmap b) { CB = ContentBottom(b); }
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
  static bool In(Bitmap b,int x,int y){ return x>=0&&y>=0&&x<b.Width&&y<b.Height; }

  public static int Bright(Bitmap b) {
    int n=0, sum=0;
    for (int y=0;y<b.Height;y+=16) for (int x=0;x<b.Width;x+=16) {
      Color c=b.GetPixel(x,y); sum += (c.R+c.G+c.B)/3; n++;
    }
    return n==0?0:sum/n;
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
    int mn=99999, mx=-1;
    for (int y=y0;y<=y1;y++) for (int x=cx-hw;x<=cx+hw;x++) {
      if (!In(b,x,y)) continue; Color c=b.GetPixel(x,y);
      if (c.R>=190&&c.G>=150&&c.B>=120) { if(x<mn)mn=x; if(x>mx)mx=x; }
    }
    int span = mx<0 ? 0 : mx-mn+1;
    int r = span==0 ? 0 : (int)Math.Round(span/sx);
    return new int[]{span, r};
  }
  // white text just above the bar: high in battle, absent in the field
  public static int BarWhite(Bitmap b) {
    int cx=b.Width/2, cb=CB; double sx=Sx(b);
    return White(b, cx-(int)(220*sx), cx+(int)(220*sx), cb-(int)(80*sx), cb-(int)(18*sx));
  }
  public static int MapHeader(Bitmap b) { return White(b, b.Width-240, b.Width-5, 42, 62); }

  // ---- centred panels ----
  static int DX(Bitmap b) { return (b.Width-REF_W)/2; }
  static int DY(Bitmap b) { int cb=CB; return (31+cb)/2 - REF_CY; }
  public static int InvTitle(Bitmap b) { int dx=DX(b), dy=DY(b); return White(b,360+dx,435+dx,262+dy,292+dy); }
  public static int WinTitle(Bitmap b) { int dx=DX(b), dy=DY(b); return White(b,470+dx,570+dx,262+dy,294+dy); }
  public static int DialogWhite(Bitmap b) { int dx=DX(b), dy=DY(b); return White(b,515+dx,625+dx,355+dy,382+dy); }
  // fraction of dark-maroon panel pixels in the item grid area: the bag is the
  // only screen that fills that rectangle with the panel colour
  public static int InvPct(Bitmap b) {
    int dx=DX(b), dy=DY(b), n=0, t=0;
    for (int y=400+dy; y<=540+dy; y++) for (int x=400+dx; x<=700+dx; x++) {
      if (!In(b,x,y)) continue; t++;
      Color c=b.GetPixel(x,y);
      if (c.R>=35&&c.R<=115&&c.G<45&&c.B<60) n++;
    }
    return t==0?0:(n*100/t);
  }

  static bool IsBorder(Color c) { return c.R>110 && c.R<190 && c.G>60 && c.G<125 && c.B>20 && c.B<100; }
  static bool IsFill(Color c) { return (c.R+c.G+c.B)>330; }

  // HP/DS bars sit inside gold frames; the fill always starts at the frame's
  // left edge, which separates a real bar (even at 9 %, drawn white) from the
  // panel border above it.
  public static int[] HpDs(Bitmap b) {
    int hpPct=-1, dsPct=-1, got=0, lastY=-99;
    double sx=Sx(b);
    int xMax=(int)(300*sx), runMax=(int)(175*sx), yMax=(int)(260*sx);
    for (int y=40; y<=Math.Min(yMax,b.Height-1) && got<2; y++) {
      int bx0=-1,bx1=-1,best=0,r=0,rs=-1;
      for (int x=10;x<=Math.Min(xMax,b.Width-1);x++) {
        if (!In(b,x,y)) { r=0; continue; }
        if (IsBorder(b.GetPixel(x,y))) { if (r==0) rs=x; r++; if (r>best) { best=r; bx0=rs; bx1=x; } }
        else r=0;
      }
      if (best>=50 && best<=runMax && (y-lastY)>=4) {
        int fill=0;
        for (int yy=y+1; yy<=y+3 && yy<b.Height; yy++) {
          int run=0;
          for (int x=bx0+1; x<=bx1; x++) {
            if (!In(b,x,yy)) break;
            if (IsFill(b.GetPixel(x,yy))) run++; else break;
          }
          if (run>fill) fill=run;
        }
        if (fill>=2) {
          int pct = fill*100/best;
          if (got==0) hpPct=pct; else dsPct=pct;
          got++; lastY=y;
        }
      }
    }
    return new int[]{hpPct,dsPct};
  }
}
'@ -ReferencedAssemblies System.Drawing

if ($Probe -ne "") {
  $ProbeList = @($Probe -split ',' | Where-Object { $_ })
  "{0,-18} {1,-10} {2,4} {3,4} {4,4} {5,5} {6,5} {7,5} {8,5} {9,4} {10,4} {11,4}" -f `
    "file","size","cb","hp","ds","r","bar","map","invPct","inv","win","dia"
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
    "{0,-18} {1,-10} {2,4} {3,4} {4,4} {5,5} {6,5} {7,5} {8,5} {9,4} {10,4} {11,4}" -f `
      (Split-Path $f -Leaf),"$($b.Width)x$($b.Height)",[F17]::CB,$hd[0],$hd[1],$pl[1],`
      [F17]::BarWhite($b),[F17]::MapHeader($b),[F17]::InvPct($b),[F17]::InvTitle($b),[F17]::WinTitle($b),[F17]::DialogWhite($b)
    $b.Dispose()
  }
  exit 0
}

$h = [F17]::Find("DW3 Online")
if ($h -eq [IntPtr]::Zero) { "game window not found"; exit 1 }
"hwnd=$h log=$LogPath"
"time,event,hp,ds,plate,note" | Set-Content $LogPath

$dirs = @( @(0x57,0x11,'W'), @(0x44,0x20,'D'), @(0x53,0x1F,'S'), @(0x41,0x1E,'A') )
$di = 0
$deadline = (Get-Date).AddSeconds($Seconds)
$basics=0; $skillFired=0; $skillNotfound=0; $walks=0
$heals=0; $healFails=0; $minHp=100; $unknown=0
$unkSig=""; $unkSame=0
$turn = 0
$noSkill = $false
$skillMiss = 0
$lastHeal = (Get-Date).AddSeconds(-60)
$logged = $false
$inBattle = $false
$w0 = 0

function Cap { param($hwnd) return [F17]::Cap($hwnd) }

# Panels hide the HP/DS bars, so "no HP reading + the maroon item grid is
# filled" means the inventory, possibly with a dialog on top. X cancels the
# dialog but does nothing to the bag itself, and I toggles the bag, so both are
# alternated until the HUD is readable again.
function CloseBag {
  for ($i = 0; $i -lt 6; $i++) {
    $c = Cap $h
    if ($null -eq $c) { return $false }
    $hdd = [F17]::HpDs($c)
    $inv = [F17]::InvPct($c)
    $c.Dispose()
    if ($hdd[0] -ge 0 -or $inv -lt 15) { return $true }
    if (($i % 2) -eq 0) { [F17]::Key($h, 0x58, 0x2D, $false) }
    else { [F17]::Key($h, 0x49, 0x17, $false) }
    Start-Sleep -Milliseconds 500
  }
  return $false
}

while ((Get-Date) -lt $deadline) {
  $img = Cap $h
  if ($null -eq $img) { Start-Sleep -Milliseconds 250; continue }
  if (-not $logged) { $w0 = $img.Width; "window=$($img.Width)x$($img.Height) contentBottom=$([F17]::CB)"; $logged = $true }

  if ([F17]::Bright($img) -lt 12) {
    $img.Dispose()
    if ([F17]::IsIconic($h)) { [void][F17]::ShowWindow($h, 4) }
    "window_minimized -> restore attempted, waiting"
    Start-Sleep -Milliseconds 1500
    continue
  }

  $ts = Get-Date -Format 'HH:mm:ss'
  $sx = $img.Width / 1300.0
  $map = [F17]::MapHeader($img)
  $bar = [F17]::BarWhite($img)
  $invPct = [F17]::InvPct($img)
  $hd  = [F17]::HpDs($img)
  $pl  = [F17]::Plate($img)
  $r = $pl[1]
  $hp = $hd[0]; $ds = $hd[1]
  $img.Dispose()

  # A real turn also lights the hint row under the bar (measured 888..1250 at
  # 1616, 752 at 1300); the in-battle item submenu keeps the tan label but
  # drops that row to 273. The threshold is scaled by sx squared because it is
  # a pixel count over a two-dimensional region.
  $turnReady = ($r -gt 0 -and $bar -ge (400 * $sx * $sx))

  # --- three signals only: the map header means "field", a readable action
  # plate means "our turn in battle", everything else is a panel or a
  # transition. X is safe on every screen that can appear here (it closes the
  # bag, cancels a dialog, and in battle only resets the cursor), so it is the
  # default. Z is needed only by panels that X cannot dismiss (MENANG! /
  # level-up), so it is released once per four identical frames: a bag gets
  # closed by the first X and never sees a Z, which matters because Z on the
  # bag opens "PAKAI KE SIAPA?" and a second Z there would spend a potion.
  if ($map -lt 300 -and -not $turnReady) {
    $sig = "$map|$r|$hp|$ds|$invPct"
    if ($sig -ne $unkSig) { $unkSig = $sig; $unkSame = 0 }
    $unkSame++
    $unknown++
    # No colour or band can separate the inventory from the MENANG! panel: both
    # fill the item grid with maroon and both hide the HP bars at 1067x718
    # (measured invPct 25 for the bag, 50 for MENANG!, and hp=-1 for both while
    # the panel animates). Keys are therefore cycled X, I, X, Z: X cancels any
    # dialog, I closes the bag, and Z is always preceded by an X so a Z can
    # never confirm a second dialog. Every screen type gets its key within four
    # steps and no pair of keys can sustain a loop.
    switch ($unkSame % 4) {
      1 { [F17]::Key($h, 0x58, 0x2D, $false) }
      2 { [F17]::Key($h, 0x49, 0x17, $false) }
      3 { [F17]::Key($h, 0x58, 0x2D, $false) }
      0 {
        [F17]::Key($h, 0x5A, 0x2C, $false)
        "$ts,panel_advance,$hp,$ds,-,Z after $unkSame frames" | Add-Content $LogPath
      }
    }
    Start-Sleep -Milliseconds 700
    continue
  }
  $unknown = 0; $unkSig = ""; $unkSame = 0

  # --- field -------------------------------------------------------------
  if ($map -ge 300) {
    if ($inBattle) { $inBattle = $false; $noSkill = $false; $skillMiss = 0 }
    if ($hp -ge 0 -and $hp -lt $minHp) { $minHp = $hp }
    $sinceHeal = ((Get-Date) - $lastHeal).TotalSeconds
    if ($hp -ge 0 -and $hp -lt $HealBelow -and $sinceHeal -gt 20) {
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
      [F17]::Key($h, 0x5A, 0x2C, $false)
      Start-Sleep -Milliseconds 700
      $c = Cap $h
      $dia2 = 0
      if ($null -ne $c) { $dia2 = [F17]::DialogWhite($c); $c.Dispose() }
      if ($dia2 -lt 250) {
        [void](CloseBag)
        $healFails++
        "$ts,heal_fail,$before,$ds,-,target dialog did not open (dia=$dia2)" | Add-Content $LogPath
        "$ts HEAL-FAIL target dialog did not open (dia=$dia2)"
        $lastHeal = Get-Date; continue
      }
      [F17]::Key($h, 0x5A, 0x2C, $false)
      Start-Sleep -Milliseconds 1100
      [void](CloseBag)
      # The HP bar can lag the confirm by a frame or two, so read up to three
      # times and keep the highest value; a single early read logged a heal as
      # "3% -> 3%" even when the potion had applied.
      $end = -1
      for ($k = 0; $k -lt 3; $k++) {
        $c = Cap $h
        if ($null -ne $c) { $v = ([F17]::HpDs($c))[0]; if ($v -gt $end) { $end = $v }; $c.Dispose() }
        if ($end -gt $before) { break }
        Start-Sleep -Milliseconds 500
      }
      if ($end -gt $before) {
        $heals++
        "$ts,heal,$before,$ds,-,hp_end=$end" | Add-Content $LogPath
        "$ts HEAL $before% -> $end%"
      } else {
        $healFails++
        "$ts,heal_noop,$before,$ds,-,hp_end=$end" | Add-Content $LogPath
        "$ts HEAL-NOOP $before% -> $end%"
      }
      $lastHeal = Get-Date; continue
    }
    $d = $dirs[$di % 4]; $di++
    [F17]::Hold($h, $d[0], $d[1], 700)
    $walks++
    Start-Sleep -Milliseconds 60; continue
  }

  # --- battle turn -------------------------------------------------------
  if (-not $inBattle) {
    # First sight of the bar: let the turn UI finish drawing before deciding.
    Start-Sleep -Milliseconds 1200
    $c = Cap $h
    if ($null -ne $c) {
      $hd0 = [F17]::HpDs($c); $p0 = [F17]::Plate($c); $c.Dispose()
      "$ts,battle_start,$($hd0[0]),$($hd0[1]),$($p0[1]),settled" | Add-Content $LogPath
      "$ts BATTLE start hp=$($hd0[0])% ds=$($hd0[1])% plate=$($p0[1])"
    }
    $inBattle = $true
  }

  if ($hp -ge 0 -and $hp -lt $minHp) { $minHp = $hp }

  # Choose the action. Read HP/DS first (above), then pick from the skill list.
  # HP below the save line means the fight must be survivable without spending
  # DS, so basic attack only and heal after the battle.
  # Use a skill whenever the DS pool can pay for it. Hammer Punch costs 25 DS
  # points and V-Breath costs 45, but $ds is a percentage of the digimon's own
  # max DS (264-374), so 25 points is only 7-10% of the bar. Thresholds are
  # therefore in bar-percent, not in DS points: 20% covers V-Breath, 10% covers
  # Hammer. A refused (greyed) slot is caught by the DS-delta check below.
  $want = 1
  if ($hp -ge 0 -and $hp -lt $SaveDsBelow) {
    $want = 1
  } elseif ($noSkill) {
    $want = 1
  } elseif ($ds -ge 20) {
    $want = 3
  } elseif ($ds -ge 10) {
    $want = 2
  }

  # Slot selection by counting, not by matching label widths: X returns the
  # cursor to slot 1 (verified at both sizes), and from slot 1 at most two
  # Right presses are needed for the three attacks we use. Reaching Tukar or
  # Kabur would take six, so no wrap can ever land on them and no width
  # comparison (which jitters by up to 8 px between frames) is needed.
  [F17]::Key($h, 0x58, 0x2D, $false)
  Start-Sleep -Milliseconds 260
  for ($i = 1; $i -lt $want; $i++) {
    [F17]::Key($h, 0x27, 0x4D, $true)
    Start-Sleep -Milliseconds 240
  }
  [F17]::Key($h, 0x5A, 0x2C, $false)
  $turn++
  Start-Sleep -Milliseconds 750

  $c = Cap $h
  $ds2 = -1; $hp2 = -1
  if ($null -ne $c) { $hd2 = [F17]::HpDs($c); $ds2 = $hd2[1]; $hp2 = $hd2[0]; $c.Dispose() }
  if ($want -eq 1) { $basics++ }
  if ($want -gt 1 -and $ds2 -ge 0 -and $ds2 -lt $ds) { $skillFired++; $skillMiss = 0 }
  if ($want -gt 1 -and -not ($ds2 -ge 0 -and $ds2 -lt $ds)) {
    # One ambiguous read is normal: the cost may not be drawn yet 750 ms after
    # the press. Only three misses in a row mean the slot really is greyed out.
    $skillMiss++
    $skillNotfound++
    if ($skillMiss -ge 3) { $noSkill = $true }
  }
  $kind = switch ($want) { 1 { "basic" } 2 { "HammerPunch" } 3 { "VBreath" } default { "?" } }
  "$ts,$kind,$hp,$ds,$want,hp2=$hp2 ds2=$ds2" | Add-Content $LogPath
  "$ts $kind hp=$hp% ds=$ds slot=$want -> hp2=$hp2 ds2=$ds2"
}

"done window=${w0}px basic_actions=$basics skill_fired=$skillFired skill_fallback=$skillNotfound heals=$heals heal_failed=$healFails unknown_screens=$unknown min_hp=$minHp field_walks=$walks"
