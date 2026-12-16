@echo off
setlocal
chcp 65001 >nul
rem AUTO 13: Cai / cap nhat Theo doi so do Diamino tu GitHub tren may nay (bam dup la xong)
rem Cai vao %LOCALAPPDATA%\TheoDoiSoDo . Giu nguyen cai dat (.ini) va lich su so do. Can AutoHotkey v2 + mang.
set "LOG=%~dp0LOG_13_%RANDOM%.txt"
echo === %date% %time% === > "%LOG%"
echo Dang cap nhat Theo doi so do Diamino ...
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm 'https://raw.githubusercontent.com/tranhoaison195/thanh-cong-cu-modaris/main/theo-doi-so-do/cai-dat.ps1' | iex" >> "%LOG%" 2>&1
echo EXIT=%errorlevel% >> "%LOG%"
echo === XONG === >> "%LOG%"
type "%LOG%"
echo.
echo Xong. Nhat ky: %LOG%
timeout /t 8
