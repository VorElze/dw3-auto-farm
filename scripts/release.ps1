# Rilis dw3-auto-farm ke GitHub: build, commit, tag, push, GitHub Release.
# Aturan lengkap: docs/RELEASE.md
#
#   .\scripts\release.ps1 -Version 2.6 -Message "ringkasan perubahan"
#   .\scripts\release.ps1 -Version 2.4 -Existing      # buat ulang aset tag lama
#
# Skrip berhenti kalau label versi di GUI atau baris changelog di README belum
# ada, jadi tag dan nomor di aplikasi tidak mungkin beda.

[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$Version,
  [string]$Message = "",
  [switch]$Existing
)

# git menulis progres ke stderr; dengan ErrorActionPreference=Stop itu dianggap
# error terminasi. Jadi error non-terminating dimatikan dan setiap perintah
# eksternal dicek lewat $LASTEXITCODE.
$ErrorActionPreference = 'Continue'
$repo = Split-Path -Parent $PSScriptRoot
Set-Location $repo

function Step([string]$t) { Write-Host ""; Write-Host "== $t" -ForegroundColor Cyan }
function Fail([string]$t) { Write-Host "GAGAL: $t" -ForegroundColor Red; exit 1 }

$Version = $Version.Trim().TrimStart('v', 'V')
$tag = "v$Version"
$dist = Join-Path $repo 'dist'

Step "repo"
if (-not (Test-Path (Join-Path $repo '.git'))) { Fail "bukan folder repo git: $repo" }
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Fail "git tidak ada di PATH" }
"folder : $repo"
"versi  : $Version (tag $tag)"

$notes = ""
$row = Select-String -Path (Join-Path $repo 'README.md') -Pattern ('^\| `' + [regex]::Escape($tag) + '` \|') |
       Select-Object -First 1
if ($row) {
  $cells = $row.Line.Trim().Trim('|').Split('|')
  if ($cells.Count -ge 2) { $notes = $cells[1].Trim() }
}

if (-not $Existing) {
  Step "cek versi di sumber dan dokumentasi"
  if (-not (Select-String -Path (Join-Path $repo 'gui\Dw3FarmGui.cs') -Pattern ('GUI v' + [regex]::Escape($Version)) -Quiet)) {
    Fail "label 'GUI v$Version' belum ada di gui/Dw3FarmGui.cs - naikkan dulu versinya"
  }
  if (-not $row) {
    Fail "baris '| ``v$Version`` | ... |' belum ada di tabel riwayat README.md"
  }
  "label GUI dan changelog cocok"

  Step "cek kondisi git"
  $branch = (git rev-parse --abbrev-ref HEAD).Trim()
  if ($branch -ne 'main') { Fail "rilis harus dari branch main (sekarang: $branch)" }
  if ($tag -and (git tag --list $tag)) { Fail "tag $tag sudah ada - jangan ditimpa, naikkan versi" }
  $dirty = @(git status --porcelain)
  if ($dirty.Count -gt 0) { "ada perubahan yang akan ikut di-commit:"; $dirty | ForEach-Object { "  $_" } }

  Step "build exe"
  $out = & (Join-Path $repo 'build-gui.cmd') 2>&1
  $out | Select-Object -Last 3 | ForEach-Object { "  $_" }
  if (-not ($out -match 'BUILD OK')) { Fail "build gagal" }
  if (-not (Test-Path (Join-Path $repo 'dw3-farm-gui.exe'))) { Fail "dw3-farm-gui.exe tidak dihasilkan" }

  Step "commit + tag"
  git add -A
  # A release with nothing staged means the version was never bumped, and the
  # script used to commit anyway: git refused ("nothing to commit"), the failure
  # was swallowed by "2>&1 | Out-Null", the tag was still created on the PREVIOUS
  # commit and pushed. v2.17 shipped that way: the tag pointed at the v2.16
  # commit, so the Release carried v2.16 code with a v2.17 name. Fail loudly.
  if (-not (git status --porcelain)) { Fail "tidak ada perubahan untuk dirilis - naikkan versi dulu" }
  $subject = if ($Message) { "${tag}: $Message" } elseif ($notes) { "${tag}: $notes" } else { $tag }
  # -m with a multi-line message breaks on Windows: git receives the newlines as
  # separate arguments ("pathspec ... did not match") and the commit fails. Write
  # the message to a file and use -F.
  $msgFile = Join-Path $env:TEMP ("dw3-commit-{0}.txt" -f $tag)
  [System.IO.File]::WriteAllText($msgFile, $subject, (New-Object System.Text.UTF8Encoding($false)))
  git commit -F $msgFile 2>&1 | ForEach-Object { "  $_" }
  if ($LASTEXITCODE -ne 0) { Fail "git commit gagal" }
  git tag -a $tag -m "$tag" 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { Fail "gagal membuat tag $tag" }
  $headNow = (git rev-parse HEAD).Trim()
  $tagAt = (git rev-parse "$tag^{commit}").Trim()
  if ($tagAt -ne $headNow) { Fail "tag $tag menunjuk $tagAt, bukan HEAD $headNow - rilis dibatalkan" }
  "tag dibuat: $tag -> $headNow"
} else {
  Step "mode -Existing: pakai tag $tag apa adanya"
  git fetch --tags --quiet 2>&1 | Out-Null
  if (-not (git tag --list $tag)) { Fail "tag $tag tidak ada di repo ini" }
}

Step "push main + tag"
git push origin main 2>&1 | ForEach-Object { "  $_" }
if ($LASTEXITCODE -ne 0) { Fail "gagal push main (cek jaringan/kredensial)" }
if (-not $Existing) {
  git push origin $tag 2>&1 | ForEach-Object { "  $_" }
  if ($LASTEXITCODE -ne 0) { Fail "gagal push tag $tag" }
}

Step "paket rilis"
if (-not (Test-Path $dist)) { New-Item -ItemType Directory -Path $dist | Out-Null }
$zip = Join-Path $dist ("dw3-auto-farm-{0}.zip" -f $tag)
if (Test-Path $zip) { Remove-Item $zip -Force }
git archive --format=zip -o $zip $tag
if (-not (Test-Path $zip)) { Fail "git archive gagal" }

Add-Type -AssemblyName System.IO.Compression.FileSystem
$exeDir = Join-Path $dist $tag
if (-not (Test-Path $exeDir)) { New-Item -ItemType Directory -Path $exeDir | Out-Null }
$exe = Join-Path $exeDir 'dw3-farm-gui.exe'
if (Test-Path $exe) { Remove-Item $exe -Force }
$archive = [System.IO.Compression.ZipFile]::OpenRead($zip)
try {
  $entry = $archive.Entries | Where-Object { $_.FullName -eq 'dw3-farm-gui.exe' } | Select-Object -First 1
  if (-not $entry) { Fail "dw3-farm-gui.exe tidak ada di dalam zip tag $tag" }
  [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $exe, $true)
} finally {
  $archive.Dispose()
}
$zipKb = [Math]::Round((Get-Item $zip).Length / 1KB)
$exeKb = [Math]::Round((Get-Item $exe).Length / 1KB)
"zip : $zip ($zipKb KB)"
"exe : $exe ($exeKb KB)"

Step "catatan rilis"
if (-not $notes) { $notes = "Rilis $tag." }
$notesFile = Join-Path $dist ("notes-{0}.md" -f $tag)
$body = @(
  "## dw3-auto-farm $tag",
  "",
  $notes,
  "",
  "### Unduh",
  "- **dw3-farm-gui.exe** - aplikasi portable satu file, klik dua kali. GUI, ikon, dan skrip bot sudah di dalam exe.",
  "- **dw3-auto-farm-$tag.zip** - paket lengkap: exe, dw3-farm.ps1, launcher .cmd, README, ikon, sumber GUI.",
  "",
  "Butuh Windows 10/11 64-bit. PowerShell dan .NET Framework 4 sudah bawaan Windows, tidak perlu install apa pun.",
  "Log jalan tersimpan di folder ``logs\`` di samping exe."
)
Set-Content -Path $notesFile -Value $body -Encoding UTF8
# Set-Content versi PowerShell 5.1 menulis BOM; UTF-8 tanpa BOM lebih rapi di
# halaman release.
$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($notesFile, ($body -join "`r`n"), $utf8)
$notesFile

Step "GitHub Release"
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { Fail "gh CLI tidak ada - install GitHub CLI lalu 'gh auth login'" }
gh auth status 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { Fail "gh belum login - jalankan 'gh auth login'" }

gh release view $tag 2>&1 | Out-Null
$releaseExists = ($LASTEXITCODE -eq 0)
$isNewest = $true
$allVersions = @(git tag --list 'v*' | ForEach-Object { $_.TrimStart('v') } |
  Where-Object { $_ -match '^\d+(\.\d+)+$' } | Sort-Object { [version]$_ })
if ($allVersions.Count -gt 0 -and $allVersions[$allVersions.Count - 1] -ne $Version) { $isNewest = $false }
if ($releaseExists) {
  "release $tag sudah ada -> perbarui catatan + unggah ulang aset"
  gh release edit $tag --notes-file $notesFile 2>&1 | ForEach-Object { "  $_" }
  if (-not $isNewest) { gh release edit $tag --latest=false 2>&1 | ForEach-Object { "  $_" } }
  gh release upload $tag $exe $zip --clobber 2>&1 | ForEach-Object { "  $_" }
} else {
  $latestArg = @()
  if (-not $isNewest) { $latestArg = @('--latest=false') }
  gh release create $tag --title "dw3-auto-farm $tag" --notes-file $notesFile @latestArg $exe $zip 2>&1 | ForEach-Object { "  $_" }
}
if ($LASTEXITCODE -ne 0) { Fail "pembuatan release gagal" }

Step "verifikasi"
gh release view $tag --json url,name,tagName,assets |
  ForEach-Object { $_ } |
  ConvertFrom-Json |
  ForEach-Object {
    "url     : $($_.url)"
    "aset    :"
    $_.assets | ForEach-Object { "  - $($_.name)  ($([Math]::Round($_.size / 1KB)) KB)" }
  }
"daftar rilis terbaru:"
gh release list --limit 5 2>&1 | ForEach-Object { "  $_" }

Write-Host ""
Write-Host "SELESAI: rilis $tag siap diunduh." -ForegroundColor Green
