@echo off
REM Builds the release of this watch face for every supported watch: Release\<device>\<Name>.prg. Author: Ivo Barbosa
title Build release
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\..\02-Tools\build-release.ps1" -Project "%~dp0Project"
echo.
pause
