@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Play-Ben10.ps1" %*
if errorlevel 1 pause
