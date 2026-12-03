@echo off
REM Exports the Connect IQ Store package (.iq) of every watch face into its Store folder. Author: Ivo Barbosa
title Build store packages
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp002-Tools\build-store.ps1" %*
echo.
pause
