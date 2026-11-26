@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0book_demo_support\start_demo.ps1"
if errorlevel 1 (
  echo.
  echo Khong mo duoc demo. Xem thong bao o tren.
  pause
)
endlocal
