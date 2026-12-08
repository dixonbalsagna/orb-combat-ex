# Takes away the Windows Firewall permission this game was given: the rules Windows added for the game's .exe files in this folder when you answered its box. Run it on each PC where the box appeared.
$me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Start-Process powershell -Verb RunAs -Wait -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + (Join-Path $PSScriptRoot 'firewall-remove.ps1') + '"'))
  exit
}
Get-ChildItem -Path $PSScriptRoot -Filter '*.exe' | ForEach-Object { netsh advfirewall firewall delete rule name=all program="$($_.FullName)" }
Write-Host "Done. You can close this window."
Start-Sleep -Seconds 4
