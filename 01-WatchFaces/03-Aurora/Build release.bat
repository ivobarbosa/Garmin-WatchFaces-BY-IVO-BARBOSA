@echo off
REM Builds the release (.prg) of this watch face into the Release folder. Author: Ivo Barbosa
title Build release
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\..\02-Tools\build-release.ps1" -Project "%~dp0Project" -Device fenix7pro
echo.
pause
