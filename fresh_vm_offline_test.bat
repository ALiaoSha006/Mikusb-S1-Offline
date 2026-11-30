@echo off
title MikuSB S1 - Fresh VM OFFLINE verification
setlocal

net session >nul 2>&1
if errorlevel 1 goto NOADMIN

set "S1DIR="
set /p "S1DIR=Paste full path of S1 folder: "
if not defined S1DIR goto NOINPUT
if not exist "%S1DIR%\Config\Config.json" goto NOFILE

echo ============================================================
echo  FRESH VM OFFLINE TEST
echo  Goal: prove NO internet is needed, not even the first time
echo ============================================================

echo.
echo === STEP 1: network status (must be OFFLINE) ===
ping -n 1 -w 1000 223.5.5.5 >nul 2>&1
if errorlevel 1 goto NETOFF
echo [WARNING] public IP 223.5.5.5 replied - VM may still be ONLINE
goto NETDONE
:NETOFF
echo [OK] public IP not reachable
:NETDONE
powershell -NoProfile -Command "try{[System.Net.Dns]::GetHostAddresses('www.baidu.com')|Out-Null;'[WARNING] public DNS worked - VM may still be ONLINE'}catch{'[OK] public DNS failed (offline confirmed)'}"

echo.
echo === STEP 2: offline config check ===
powershell -NoProfile -Command "$p='%S1DIR%\Config\Config.json'; $j=Get-Content -LiteralPath $p -Raw|ConvertFrom-Json; 'SetAllProxy = ' + $j.Loader.SetAllProxy; 'Proxy.Port  = ' + $j.Proxy.Port; if($j.Loader.SetAllProxy -eq $true){'[OK] offline mode is ON'}else{'[WARN] offline mode OFF - RUN enable_offline_mode.bat FIRST'}"

echo.
echo === STEP 3: hosts / portproxy (should be clean on a fresh VM) ===
powershell -NoProfile -Command "$p=Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'; $h=Select-String -LiteralPath $p -Pattern '(?i)xoyo' -ErrorAction SilentlyContinue; if($h){$h|ForEach-Object{$_.Line}}else{'hosts: no xoyo entries (good)'}"
netsh interface portproxy show v4tov4

echo.
echo === STEP 4: start server, then game ===
echo 1) Start the server (the yi-jian-qi-dong .cmd)
echo 2) Type 'game' to launch the client
echo 3) Come BACK here and press any key to capture evidence
echo.
pause

echo.
echo === STEP 5: capture evidence ===
echo --- 5.1 Game.exe TCP connections (expect only 127.0.0.1) ---
powershell -NoProfile -Command "$gp=Get-Process Game -ErrorAction SilentlyContinue; if(-not $gp){'Game.exe NOT running'}else{$ids=$gp.Id; $c=Get-NetTCPConnection -OwningProcess $ids -ErrorAction SilentlyContinue; if(-not $c){'Game.exe has no TCP connections'}else{$c|Select-Object LocalAddress,LocalPort,RemoteAddress,RemotePort,State|Format-Table -AutoSize}}"

echo.
echo --- 5.2 live monitor: non-local connections, 10 samples x 3s ---
powershell -NoProfile -Command "$gp=Get-Process Game -ErrorAction SilentlyContinue; if(-not $gp){'Game.exe not running, skip'}else{1..10|ForEach-Object{$c=@(Get-NetTCPConnection -OwningProcess $gp.Id -ErrorAction SilentlyContinue|Where-Object{$_.RemoteAddress -notmatch '^(127\.|0\.0\.0\.0|::1|::$|224\.)'}); ('t+'+(($_-1)*3)+'s: '+$c.Count+' non-local connection(s)'); Start-Sleep 3}}"

echo.
echo --- 5.3 Game.log errors ---
powershell -NoProfile -Command "$p='%S1DIR%\Client_User_Data\Saved\Logs\Game.log'; if(Test-Path -LiteralPath $p){Get-Content -LiteralPath $p -Tail 4000|Select-String -Pattern 'Could not resolve host|libcurl error|HTTP code: 0|request failed'|Select-Object -Last 30|ForEach-Object{$_.Line}}else{'Game.log not found'}"

echo.
echo --- 5.4 Server.log tail ---
powershell -NoProfile -Command "$p='%S1DIR%\Config\Logs\Server.log'; if(Test-Path -LiteralPath $p){Get-Content -LiteralPath $p -Tail 25}else{'Server.log not found'}"

echo.
echo === STEP 6: how to read the result ===
echo If you ENTERED the game and all Game.exe connections are 127.0.0.1:
echo   ==^> PROVEN: no internet needed, not even on the first run.
echo If game is STUCK at "server not open", or any public IP / DNS error shows:
echo   ==^> copy the WHOLE output and send it to me.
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
