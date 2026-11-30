@echo off
title MikuSB S1 - Offline Mode (SetAllProxy)
setlocal

net session >nul 2>&1
if errorlevel 1 goto NOADMIN

set "S1DIR="
set /p "S1DIR=Paste full path of S1 folder: "
if not defined S1DIR goto NOINPUT
if not exist "%S1DIR%\Config\Config.json" goto NOFILE

if /i "%~1"=="remove" goto REMOVE

echo ============================================================
echo  OFFLINE MODE: make SDK send ALL traffic via local proxy
echo  - Config.json Loader.SetAllProxy = true
echo  - ALL_PROXY = socks5h://127.0.0.1:18888
echo  - remove the old xgdata hosts + 893 portproxy workaround
echo ============================================================

echo.
echo === 1. Backup Config.json ===
powershell -NoProfile -Command "$p='%S1DIR%\Config\Config.json'; Copy-Item -LiteralPath $p -Destination ($p+'.offline.bak') -Force; if(Test-Path ($p+'.offline.bak')){'Backup OK: Config.json.offline.bak'}else{'Backup FAILED'}"

echo.
echo === 2. Set Loader.SetAllProxy = true ===
powershell -NoProfile -Command "$p='%S1DIR%\Config\Config.json'; $j=Get-Content -LiteralPath $p -Raw | ConvertFrom-Json; if(-not $j.Loader){$j|Add-Member -NotePropertyName Loader -NotePropertyValue ([pscustomobject]@{})} ; $lm=$j.Loader | ConvertTo-Json -Compress; if($lm -notmatch 'SetAllProxy'){ $j.Loader | Add-Member -NotePropertyName SetAllProxy -NotePropertyValue $true } else { $j.Loader.SetAllProxy=$true }; ($j | ConvertTo-Json -Depth 20) | Set-Content -LiteralPath $p -Encoding UTF8; $k=(Get-Content -LiteralPath $p -Raw | ConvertFrom-Json).Loader.SetAllProxy; 'Loader.SetAllProxy = ' + $k"

echo.
echo === 3. Show Proxy port from config ===
powershell -NoProfile -Command "$j=Get-Content -LiteralPath '%S1DIR%\Config\Config.json' -Raw | ConvertFrom-Json; 'Proxy.Enabled = ' + $j.Proxy.Enabled; 'Proxy.Port    = ' + $j.Proxy.Port"

echo.
echo === 4. Clean up OLD workaround (xgdata hosts + 893 portproxy) ===
powershell -NoProfile -Command "$p=Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'; if(Test-Path -LiteralPath $p){$lines=Get-Content -LiteralPath $p -ErrorAction SilentlyContinue | Where-Object { $_ -notmatch '(?i)xgdata\.xoyo\.games' }; Set-Content -LiteralPath $p -Value $lines -Encoding ASCII; 'Removed xgdata.xoyo.games from hosts (if any)'}else{'hosts not found'}"
netsh interface portproxy delete v4tov4 listenaddress=127.0.0.1 listenport=893 >nul 2>&1
echo Removed portproxy 127.0.0.1:893

echo.
echo === 5. Current portproxy rules ===
netsh interface portproxy show v4tov4

echo.
echo DONE. Now restart the SERVER, then start the game with 'game'.
echo The SDK should send all requests to the local proxy (18888).
echo If it still fails, run check_offline.bat and send the output.
goto END

:REMOVE
echo === Restoring original Config.json from backup ===
powershell -NoProfile -Command "$p='%S1DIR%\Config\Config.json'; $b=$p+'.offline.bak'; if(Test-Path -LiteralPath $b){Copy-Item -LiteralPath $b -Destination $p -Force; 'Restored Config.json'}else{'No backup found; nothing to restore'}"
echo === Restoring old workaround is optional; leaving hosts/portproxy as-is ===
goto END

:NOADMIN
echo [ERROR] Right-click this .bat and choose "Run as administrator".
goto END
:NOINPUT
echo [ERROR] No path entered.
goto END
:NOFILE
echo [ERROR] Config.json not found at: %S1DIR%\Config\Config.json
goto END
:END
echo.
pause
