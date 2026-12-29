param([ValidateSet('get','test','analyze','format','web','tv','apk','buildWeb','check')]$Action='check',[string]$Device)
$ErrorActionPreference='Stop'
function Invoke-CheckedCommand {
 param($Executable,[string[]]$Arguments)
 & $Executable @Arguments
 if ($LASTEXITCODE -ne 0) { throw "$Executable $Arguments failed ($LASTEXITCODE)" }
}
Push-Location "$PSScriptRoot/.."
try {
 if ($Action -in 'get','check') { Invoke-CheckedCommand flutter @('pub','get') }
 $dirs=@(Get-ChildItem apps,packages -Directory | ForEach-Object { $_.FullName })
 if ($Action -in 'format','check') {
 $params=@('format')
 if ($Action -eq 'check') { $params+=@('--output=none','--set-exit-if-changed') }
 Invoke-CheckedCommand dart ($params + @(Get-ChildItem apps/*/lib,apps/*/test,packages/*/lib,packages/*/test -Directory | ForEach-Object { $_.FullName }))
 }
 if ($Action -in 'analyze','check') { Invoke-CheckedCommand flutter @('analyze','--no-pub') }
 if ($Action -in 'test','check') {
 foreach ($dir in $dirs) {
 if (Test-Path "$dir/test") {
 Push-Location $dir
 try { Invoke-CheckedCommand flutter @('test','--no-pub') } finally { Pop-Location }
 }
 }
 }
 switch ($Action) {
 web { Set-Location apps/ipad_app; Invoke-CheckedCommand flutter @('run','-d','chrome') }
 tv { Set-Location apps/tv_app; if($Device){ Invoke-CheckedCommand flutter @('run','-d',$Device) } else { Invoke-CheckedCommand flutter @('run') } }
 apk { Set-Location apps/tv_app; Invoke-CheckedCommand flutter @('build','apk','--debug') }
 buildWeb { Set-Location apps/ipad_app; Invoke-CheckedCommand flutter @('build','web') }
 }
} finally { Pop-Location }

