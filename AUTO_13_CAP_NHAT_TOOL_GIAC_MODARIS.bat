@echo off
setlocal
chcp 65001 >nul
rem AUTO 13: Cai / cap nhat 2 tool tu GitHub tren may nay (bam dup la xong)
rem  - Theo doi so do Diamino  -> %LOCALAPPDATA%\TheoDoiSoDo
rem  - Thanh cong cu Modaris   -> %LOCALAPPDATA%\ThanhCongCuModaris
rem Giu nguyen cai dat (.ini), API key va lich su so do. Can AutoHotkey v2 + mang.
set "NGUON=https://raw.githubusercontent.com/tranhoaison195/thanh-cong-cu-modaris/main"
set "LOG=%~dp0LOG_13_%RANDOM%.txt"
echo === %date% %time% === > "%LOG%"

echo [1/2] Theo doi so do Diamino ...
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm '%NGUON%/theo-doi-so-do/cai-dat.ps1' | iex" >> "%LOG%" 2>&1
echo THEO_DOI_EXIT=%errorlevel% >> "%LOG%"

echo [2/2] Thanh cong cu Modaris ...
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm '%NGUON%/cai-dat-modaris.ps1' | iex" >> "%LOG%" 2>&1
echo MODARIS_EXIT=%errorlevel% >> "%LOG%"

echo === XONG === >> "%LOG%"
type "%LOG%"
echo.
echo Xong. Nhat ky: %LOG%
timeout /t 8
