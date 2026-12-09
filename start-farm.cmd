@echo off
REM ============================================================
REM  DW3 Online - background auto farm
REM  Cara pakai: klik dua kali file ini, atau
REM  start-farm.cmd 10     (10 = menit, default 60)
REM  Hentikan: tutup jendela ini atau tekan Ctrl+C
REM ============================================================
setlocal
set MIN=%1
if "%MIN%"=="" set MIN=60
set SEC=0
set /a SEC=%MIN%*60
set LOG=%~dp0farm-%RANDOM%.log
echo Menjalankan auto farm selama %MIN% menit...
echo Log: %LOG%
echo.
echo Jangan minimize jendela game. Boleh ditutup jendela lain di atasnya.
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0dw3-farm.ps1" -Seconds %SEC% -LogPath "%LOG%"
echo.
echo Selesai. Ringkasan ada di baris terakhir di atas dan di %LOG%
pause
