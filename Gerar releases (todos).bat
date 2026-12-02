@echo off
REM Compila todos os mostradores e atualiza Release\<Nome>.prg de cada um. Autor: Ivo Barbosa
title Gerar releases de todos os mostradores
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp002-Ferramentas\compilar-todos.ps1" -Release %*
echo.
pause
