@echo off
chcp 65001 >nul
cd /d "%~dp0"

net session >nul 2>&1
if errorlevel 1 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo.
echo   1 - diagnostico (nao altera nada)
echo   2 - hwid, permanente (precisa da iso montada)
echo   3 - kms, 180 dias
echo   4 - sair
echo.
set /p op=opcao: 

if "%op%"=="1" powershell -NoProfile -ExecutionPolicy Bypass -File ".\01-diagnostico.ps1"
if "%op%"=="2" powershell -NoProfile -ExecutionPolicy Bypass -File ".\02-hwid.ps1"
if "%op%"=="3" powershell -NoProfile -ExecutionPolicy Bypass -File ".\03-kms.ps1"
if "%op%"=="4" exit /b

echo.
pause
