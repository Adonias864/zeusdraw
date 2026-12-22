@echo off
setlocal
title ZeusLaser - Restaurar versao anterior
echo Feche o ZeusDraw e o ZeusLaser antes de restaurar.
choice /C SN /N /M "Restaurar o plugin que estava instalado antes? [S/N] "
if errorlevel 2 exit /b 0
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; try { $root=(Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw' -Name InstallLocation -ErrorAction SilentlyContinue).InstallLocation; if(-not $root) { $root=Join-Path $env:LOCALAPPDATA 'Programs\ZeusDraw' }; $dst=Join-Path $root 'LaserGRBL\LaserGRBL.exe'; $bak=$dst+'.antes-perfis-1.0.1'; if(Get-Process -Name ZeusDraw,LaserGRBL -ErrorAction SilentlyContinue) { throw 'Feche os programas primeiro.' }; if(!(Test-Path -LiteralPath $dst -PathType Leaf) -or !(Test-Path -LiteralPath $bak -PathType Leaf)) { throw 'Copia anterior nao encontrada.' }; if((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash -ne '__SHA256__') { throw 'A versao instalada nao e a deste pacote; nada foi alterado.' }; $tmp=$dst+'.restaurar'; if(Test-Path -LiteralPath $tmp) { throw 'Existe um arquivo temporario anterior.' }; [IO.File]::Copy($bak,$tmp,$false); $replaced=$dst+'.depois-perfis-1.0.1-'+(Get-Date -Format 'yyyyMMddHHmmss'); [IO.File]::Replace($tmp,$dst,$replaced,$true); Remove-Item -LiteralPath $bak; Write-Host 'Versao anterior restaurada.' -ForegroundColor Green; exit 0 } catch { Write-Host $_.Exception.Message -ForegroundColor Red; exit 1 }"
echo.
pause
