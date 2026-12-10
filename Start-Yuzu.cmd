@echo off
setlocal
title Yuzu Video Studio

set "PYTHONIOENCODING=utf-8"

set "YUZU_PROJECT_DIR=%~dp0"
powershell.exe -NoProfile -Command "Start-Process -FilePath 'powershell.exe' -WorkingDirectory $env:YUZU_PROJECT_DIR -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','scripts\Watch-YuzuVideoSound.ps1' -WindowStyle Hidden"

call "%~dp0upstream\h3-creator-studio\run.bat" --open
exit /b %errorlevel%
