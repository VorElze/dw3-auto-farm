# Gagal kalau ada tombol Enter (VK 0x0D) yang dikirim ke game.
# Aturan lengkap: AGENTS.md, bagian "Tombol game (WAJIB)".
# Enter membuka kotak free chat; kotak itu memegang fokus keyboard dan menelan
# semua tombol bot sesudahnya, jadi giliran menggantung. Pakai Z (0x5A, scan
# 0x2C) untuk semua konfirmasi. Skrip ini dipanggil build-gui.cmd dan
# scripts/release.ps1, jadi update dari PC mana pun tidak bisa lolos tanpa cek.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$bad = New-Object System.Collections.Generic.List[object]

function Scan([string]$path, [string]$comment) {
  if (-not (Test-Path $path)) { return }
  $n = 0
  foreach ($line in Get-Content -LiteralPath $path) {
    $n++
    $code = $line
    $i = $code.IndexOf($comment)
    if ($i -ge 0) { $code = $code.Substring(0, $i) }
    if ($code -match '0x0D') {
      $bad.Add([pscustomobject]@{ File = $path; Line = $n; Text = $line.Trim() })
    }
  }
}

Scan (Join-Path $repo 'dw3-farm.ps1') '#'
Scan (Join-Path $repo 'gui\Dw3FarmGui.cs') '//'

if ($bad.Count -gt 0) {
  Write-Host 'GAGAL: tombol Enter (0x0D) masih dikirim ke game.' -ForegroundColor Red
  Write-Host 'Ganti dengan Z: [F17]::Key($h, 0x5A, 0x2C, $false).' -ForegroundColor Red
  Write-Host 'Lihat AGENTS.md, bagian "Tombol game (WAJIB)".' -ForegroundColor Red
  foreach ($b in $bad) {
    Write-Host ("  {0}:{1}  {2}" -f (Split-Path -Leaf $b.File), $b.Line, $b.Text)
  }
  exit 1
}

Write-Host 'OK: tidak ada Enter (0x0D) yang dikirim ke game.'
