@echo off
REM Builds all watch faces (fenix7pro and fenix7pronowifi) and shows errors and warnings. Author: Ivo Barbosa
title Build all watch faces
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp002-Tools\build-all.ps1" %*
echo.
pause
