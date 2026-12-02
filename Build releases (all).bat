@echo off
REM Builds all watch faces and updates Release\<Name>.prg of each one. Author: Ivo Barbosa
title Build releases of all watch faces
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp002-Ferramentas\compilar-todos.ps1" -Release %*
echo.
pause
