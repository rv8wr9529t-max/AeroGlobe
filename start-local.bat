@echo off
setlocal
cd /d "%~dp0"
set "AG_PORT=%~1"
if "%AG_PORT%"=="" set "AG_PORT=8080"
echo Starting AeroGlobe local preview at http://127.0.0.1:%AG_PORT%/ (if that port is busy, serve.ps1 picks the next free port and prints the real URL below)
echo Keep this window open while playing. Usage: start-local.bat [port]
where powershell >nul 2>&1
if %ERRORLEVEL%==0 (powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve.ps1" -Port %AG_PORT%) else (pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve.ps1" -Port %AG_PORT%)
pause