@echo off
REM ============================================================
REM  DW3 Online - background auto farm + auto fishing
REM  Cara pakai:
REM    klik dua kali file ini        -> jalan TERUS sampai Ctrl+C
REM    start-farm-fish.cmd 120       -> hanya 120 menit
REM    start-farm-fish.cmd 0         -> tanpa batas (sama seperti klik dua kali)
REM  Hentikan: tutup jendela ini atau tekan Ctrl+C
REM
REM  Syarat: karakter HARUS sudah berdiri di tepi air/dermaga
REM  sampai ikon kail (biru pucat bergaris putih) muncul di atas
REM  digimon. Bot tidak mencari tempat memancing sendiri; dia
REM  menahan posisi lalu memancing di titik itu.
REM ============================================================
setlocal
set MIN=%1
if "%MIN%"=="" set MIN=0
if /I "%MIN%"=="inf" set MIN=0
set SEC=0
set /a SEC=%MIN%*60
if "%SEC%"=="0" (
  echo Menjalankan auto farm + mancing TANPA BATAS WAKTU.
  echo Hentikan: tutup jendela ini atau tekan Ctrl+C.
) else (
  echo Menjalankan auto farm + mancing selama %MIN% menit...
)
set LOG=%~dp0logs\fish-%RANDOM%.log
if not exist "%~dp0logs" mkdir "%~dp0logs"
echo Log: %LOG%
echo.
echo Pastikan ikon kail sudah terlihat di atas digimon Anda.
echo Jangan minimize jendela game. Boleh ditutup jendela lain di atasnya.
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0dw3-farm.ps1" -Seconds %SEC% -LogPath "%LOG%" -Fish
echo.
echo Selesai. Ringkasan ada di baris terakhir di atas dan di %LOG%
pause
