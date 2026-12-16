@echo off
rem SUA LOI / KHOI DONG LAI "Theo doi so do" khi bi do, bao loi hoac chay sai.
rem 1. Tat han tool dang chay
rem 2. Tai lai ban moi nhat tu GitHub, cai de (giu nguyen cai dat .ini va lich su so do)
rem 3. Mo lai tool. Neu may khong vao duoc mang thi chi tat va mo lai ban dang co.
setlocal
rem chay ban sao trong TEMP, vi buoc 2 co the thay chinh file nay
if /i not "%~1"=="tam" (copy /y "%~f0" "%TEMP%\KhoiDongLai-TheoDoiSoDo.bat" >nul & call "%TEMP%\KhoiDongLai-TheoDoiSoDo.bat" tam & exit /b)
set "DICH=%LOCALAPPDATA%\TheoDoiSoDo"
echo [1/3] Dang tat Theo doi so do ...
taskkill /im TheoDoiSoDo.exe /f >nul 2>&1
powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name like 'AutoHotkey%%'\" | ? { $_.CommandLine -match 'theo-doi-so-do' } | %% { Stop-Process -Id $_.ProcessId -Force }" >nul 2>&1
echo [2/3] Dang tai ban moi nhat tu GitHub ...
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm 'https://raw.githubusercontent.com/tranhoaison195/thanh-cong-cu-modaris/main/theo-doi-so-do/cai-dat.ps1' | iex"
if errorlevel 1 (
    echo Khong tai duoc ban moi - mo lai ban dang co tren may.
    if exist "%DICH%\theo-doi-so-do.ahk" start "" "%DICH%\theo-doi-so-do.ahk"
    if exist "%DICH%\TheoDoiSoDo.exe" start "" "%DICH%\TheoDoiSoDo.exe"
)
echo [3/3] Xong.
timeout /t 4 >nul
