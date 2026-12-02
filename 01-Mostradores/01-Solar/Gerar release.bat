@echo off
REM Gera a release (.prg) deste mostrador na pasta Release. Autor: Ivo Barbosa
title Gerar release
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\..\02-Ferramentas\gerar-release.ps1" -Projeto "%~dp0Projeto" -Device fenix7pro
echo.
pause
