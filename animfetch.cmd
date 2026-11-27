@echo off
rem animfetch - animated ASCII fastfetch for Windows
rem https://github.com/abysth/animfetch
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0animfetch.ps1" %*
exit /b %errorlevel%
