@echo off
REM ============================================================
REM  Build dw3-farm-gui.exe (portable, .NET Framework 4 saja).
REM  Hasil: dw3-farm-gui.exe di folder ini.
REM  dw3-farm.ps1 ikut ditanam sebagai resource, jadi exe tetap
REM  bisa jalan walau sendirian; kalau di sebelahnya ada
REM  dw3-farm.ps1, file itu yang dipakai (gampang di-update).
REM ============================================================
setlocal
set CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe
if not exist "%CSC%" set CSC=%WINDIR%\Microsoft.NET\Framework\v4.0.30319\csc.exe
if not exist "%CSC%" (
  echo csc.exe .NET Framework 4 tidak ditemukan.
  exit /b 1
)
REM Aturan tombol: Enter (0x0D) tidak boleh dikirim ke game (membuka free chat).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\check-keys.ps1"
if errorlevel 1 (
  echo BUILD DIBATALKAN: masih ada tombol Enter di kode. Pakai Z.
  exit /b 1
)
"%CSC%" /nologo /target:winexe /optimize+ /platform:anycpu ^
  /out:"%~dp0dw3-farm-gui.exe" ^
  /win32icon:"%~dp0dw3-farm.ico" ^
  /r:System.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll /r:System.Management.dll /r:System.Web.Extensions.dll ^
  /resource:"%~dp0dw3-farm.ps1",dw3-farm.ps1 ^
  /resource:"%~dp0dw3-farm.ico",dw3-farm.ico ^
  "%~dp0gui\Dw3FarmGui.cs"
if errorlevel 1 (
  echo BUILD GAGAL
  exit /b 1
)
echo BUILD OK: %~dp0dw3-farm-gui.exe
