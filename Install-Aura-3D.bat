@echo off
title Aura 3D installer
set "AURADIR=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=Get-Content -LiteralPath '%~f0' -Raw; iex $s.Substring($s.LastIndexOf('#PS#'))"
echo.
pause
exit /b
#PS#
$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
$base='https://github.com/bob21084/aura-3d/releases/latest/download/'
$dir=Join-Path $env:LOCALAPPDATA 'Aura3DInstaller'; New-Item -ItemType Directory -Force $dir | Out-Null
$adb=Join-Path $dir 'platform-tools\adb.exe'
Write-Host ''; Write-Host '  AURA 3D INSTALLER' -ForegroundColor Yellow; Write-Host '  Works for XREAL Aura and Meta Quest 3'; Write-Host ''
try {
  if(!(Test-Path $adb)){ Write-Host '  Getting Google''s Android install tool (first time only)...'; $z=Join-Path $dir 'pt.zip'; Invoke-WebRequest 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' -OutFile $z -UseBasicParsing; Expand-Archive $z $dir -Force; Remove-Item $z }
  $ErrorActionPreference='Continue'
  & $adb start-server 2>$null | Out-Null
  Write-Host '  Plug your headset into this PC with a USB cable, then put it on.'
  Write-Host '  If it asks "Allow USB debugging?", choose Always allow.'
  $serial=$null; $told=$false; $limit=(Get-Date).AddMinutes(5)
  while(!$serial -and (Get-Date) -lt $limit){
    foreach($l in (& $adb devices 2>$null)){
      if($l -match '^(\S+)\s+device$'){
        $m=(& $adb -s $Matches[1] shell getprop ro.product.manufacturer 2>$null | Out-String).Trim(); $n=(& $adb -s $Matches[1] shell getprop ro.product.model 2>$null | Out-String).Trim()
        $f=(& $adb -s $Matches[1] shell pm list features 2>$null | Out-String)
        $id=($l -split '\s+')[0]
        if("$m $n" -match 'Oculus|Meta|Quest'){ $serial=$id; $apk='Aura-3D-Quest3.apk'; $name="Meta $n" }
        elseif("$m $n" -match 'XREAL|Aura' -or $f -match 'android\.software\.xr'){ $serial=$id; $apk='Aura-3D.apk'; $name="$m $n" }
        elseif(!$told){ $told=$true; Write-Host "  Skipping $m $n - it isn't an Aura or a Quest." }
      } elseif($l -match 'unauthorized' -and !$told){ $told=$true; Write-Host '  Found it. Now allow USB debugging inside the headset...' -ForegroundColor Yellow }
    }
    if(!$serial){ Start-Sleep 2 }
  }
  if(!$serial){ Write-Host ''; Write-Host '  No headset found. Check these, then run this again:' -ForegroundColor Red; Write-Host '   - Developer mode / USB debugging is on (the web page shows how)'; Write-Host '   - The cable carries data, not only power'; return }
  Write-Host "  Found: $name" -ForegroundColor Green
  Write-Host '  Downloading the newest Aura 3D...'; $file=Join-Path $dir $apk
  $local=Join-Path $env:AURADIR $apk; $ErrorActionPreference='Stop'
  try { Invoke-WebRequest ($base+$apk) -OutFile $file -UseBasicParsing } catch { if(Test-Path -LiteralPath $local){ Write-Host '  Using the copy in this folder.'; $file=$local } else { throw } }
  $ErrorActionPreference='Continue'
  Write-Host '  Installing...'; $out=(& $adb -s $serial install -r $file 2>&1 | Out-String)
  if($out -match 'Success'){ Write-Host ''; Write-Host '  DONE! Aura 3D is on your headset.' -ForegroundColor Green; if($apk -match 'Quest'){ Write-Host '  Look in your app library. If you don''t see it, check Unknown Sources.' } else { Write-Host '  Look for Aura 3D in your apps.' } }
  else { Write-Host '  It didn''t install. The headset said:' -ForegroundColor Red; Write-Host $out }
} catch { Write-Host "  Something went wrong: $($_.Exception.Message)" -ForegroundColor Red }
