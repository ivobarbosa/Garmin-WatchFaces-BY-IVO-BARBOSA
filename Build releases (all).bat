@echo off
REM Builds all watch faces and updates Release\<Name>.prg of each one. Author: Ivo Barbosa
title Build releases of all watch faces
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp002-Tools\build-all.ps1" -Release %*
echo.
pause
