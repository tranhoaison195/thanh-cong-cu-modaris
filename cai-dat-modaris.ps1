# Cai / cap nhat "Thanh cong cu Modaris" truc tiep tu GitHub (khong can tai zip).
# Chay: Win+R, dan lenh:
#   powershell -ExecutionPolicy Bypass -c "irm https://raw.githubusercontent.com/tranhoaison195/thanh-cong-cu-modaris/main/cai-dat-modaris.ps1 | iex"
# Giu nguyen thanh-cong-cu-modaris.ini (cai dat, API key).
$ErrorActionPreference = 'Stop'
$nguon = 'https://raw.githubusercontent.com/tranhoaison195/thanh-cong-cu-modaris/main/'
$dich  = Join-Path $env:LOCALAPPDATA 'ThanhCongCuModaris'
$ahk   = Join-Path $env:ProgramFiles 'AutoHotkey\v2\AutoHotkey64.exe'
if (-not (Test-Path $ahk)) {
    Write-Host 'May nay chua co AutoHotkey v2. Cai truoc tu: https://www.autohotkey.com/download/ahk-v2.exe' -ForegroundColor Yellow
    Read-Host 'Nhan Enter de dong'; return
}
Write-Host "Dang tai ban moi nhat vao $dich ..."
New-Item -ItemType Directory -Force -Path $dich | Out-Null
$tam = Join-Path $env:TEMP ('ThanhCongCuModaris-cai-' + [guid]::NewGuid())
New-Item -ItemType Directory -Force -Path $tam | Out-Null
$t = [DateTime]::Now.Ticks
Invoke-WebRequest -UseBasicParsing ($nguon + 'phien-ban.txt?t=' + $t) -OutFile (Join-Path $tam 'phien-ban.txt')
$ds = (Get-Content -Encoding UTF8 (Join-Path $tam 'phien-ban.txt')) | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' }
foreach ($ten in ($ds | Select-Object -Skip 1)) {
    if ($ten -match '\.\.|[:\\/]' -or $ten -match '\.ini$') { continue }
    Invoke-WebRequest -UseBasicParsing ($nguon + $ten + '?t=' + $t) -OutFile (Join-Path $tam $ten)
}
# tat tool dang chay roi chep de
Get-CimInstance Win32_Process -Filter "Name like 'AutoHotkey%'" | Where-Object { $_.CommandLine -match 'thanh-cong-cu-modaris' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Get-Process ThanhCongCuModaris -ErrorAction SilentlyContinue | Stop-Process -Force
Copy-Item (Join-Path $tam '*') $dich -Force
Remove-Item $tam -Recurse -Force
$chay = Join-Path $dich 'thanh-cong-cu-modaris.ahk'
$s = New-Object -ComObject WScript.Shell
foreach ($d in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('Startup'))) {
    $l = $s.CreateShortcut((Join-Path $d 'Thanh cong cu Modaris.lnk')); $l.TargetPath = $chay; $l.WorkingDirectory = $dich; $l.Save()
}
Start-Process $chay -WorkingDirectory $dich
Write-Host ("Da cai xong ban " + $ds[0] + ". Tool tu chay cung Windows va tu cap nhat.") -ForegroundColor Green
