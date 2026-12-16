@echo off
setlocal
chcp 65001 >nul
rem AUTO 14: Cai / cap nhat Thanh cong cu Modaris tu GitHub tren may nay (bam dup la xong)
rem Cai vao %LOCALAPPDATA%\ThanhCongCuModaris . Giu nguyen cai dat (.ini), API key. Can AutoHotkey v2 + mang.
set "LOG=%~dp0LOG_14_%RANDOM%.txt"
echo === %date% %time% === > "%LOG%"
echo Dang cap nhat Thanh cong cu Modaris ...
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm 'https://raw.githubusercontent.com/tranhoaison195/thanh-cong-cu-modaris/main/cai-dat-modaris.ps1' | iex" >> "%LOG%" 2>&1
echo EXIT=%errorlevel% >> "%LOG%"
echo === XONG === >> "%LOG%"
type "%LOG%"
echo.
echo Xong. Nhat ky: %LOG%
timeout /t 8
