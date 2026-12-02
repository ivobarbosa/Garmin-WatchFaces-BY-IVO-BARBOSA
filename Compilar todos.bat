@echo off
REM Compila todos os mostradores (fenix7pro e fenix7pronowifi) e mostra erros e avisos. Autor: Ivo Barbosa
title Compilar todos os mostradores
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp002-Ferramentas\compilar-todos.ps1" %*
echo.
pause
