@echo off
setlocal
title ZeusLaser - Atualizacao dos perfis
echo Feche o ZeusDraw e o ZeusLaser antes de atualizar.
echo Esta atualizacao substitui SOMENTE o plugin e deixa uma copia da versao anterior.
echo.
choice /C SN /N /M "Instalar os novos perfis? [S/N] "
if errorlevel 2 exit /b 0
set "ZEUS_INSTALL_MEDIA=%~dp0"
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; try { $root=(Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw' -Name InstallLocation -ErrorAction SilentlyContinue).InstallLocation; if(-not $root) { $root=Join-Path $env:LOCALAPPDATA 'Programs\ZeusDraw' }; $editor=Join-Path $root 'ZeusDraw.exe'; $dst=Join-Path $root 'LaserGRBL\LaserGRBL.exe'; $src=Join-Path $env:ZEUS_INSTALL_MEDIA 'LaserGRBL.exe'; $bak=$dst+'.antes-perfis-1.0.1'; if(!(Test-Path -LiteralPath $editor -PathType Leaf) -or !(Test-Path -LiteralPath $dst -PathType Leaf)) { throw 'Instalacao do ZeusDraw nao localizada.' }; if(Get-Process -Name ZeusDraw,LaserGRBL -ErrorAction SilentlyContinue) { throw 'Feche o ZeusDraw e o ZeusLaser e tente novamente.' }; $expected='__SHA256__'; if((Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash -ne $expected) {throw 'O arquivo de atualizacao nao passou na verificacao.'}; if((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash -eq $expected) { Write-Host 'Os perfis ja estao instalados.'; exit 0 }; $ver=[Reflection.AssemblyName]::GetAssemblyName($dst).Version; if($ver.Major -ne 7 -or $ver.Minor -ne 14 -or $ver.Build -ne 1) { throw 'Versao do plugin diferente da esperada; nada foi alterado.' }; if(Test-Path -LiteralPath $bak) { throw 'Ja existe uma copia de seguranca anterior. Restaure-a antes de atualizar novamente.' }; $tmp=$dst+'.novo'; if(Test-Path -LiteralPath $tmp) { throw 'Existe um arquivo temporario anterior; nada foi alterado.' }; [IO.File]::Copy($src,$tmp,$false); if((Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ne $expected) {Remove-Item -LiteralPath $tmp; throw 'Falha copiando o arquivo.'}; [IO.File]::Replace($tmp,$dst,$bak,$true); Write-Host 'Atualizacao instalada. Abra o ZeusDraw novamente.' -ForegroundColor Green; Write-Host 'A copia anterior esta preservada.'; exit 0 } catch { Write-Host $_.Exception.Message -ForegroundColor Red; exit 1 }"
echo.
pause
