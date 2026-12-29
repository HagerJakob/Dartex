param([ValidateSet('get','test','analyze','format','web','tv','apk','buildWeb','check')]$Action='check',[string]$Device)
$ErrorActionPreference='Stop'
function Invoke-CheckedCommand {
 param($Executable,[string[]]$Arguments)
 & $Executable @Arguments
 if ($LASTEXITCODE -ne 0) { throw "$Executable command failed ($LASTEXITCODE)" }
}
function Get-SupabaseDartDefines {
 $envFile = Join-Path $PSScriptRoot '..\.env'
 if (-not (Test-Path $envFile)) { return @() }
 $values = @{}
 foreach ($line in Get-Content $envFile) {
  if ($line -match '^\s*(SUPABASE_URL|SUPABASE_PUBLISHABLE_KEY)\s*=\s*(.*?)\s*$') {
   $values[$Matches[1]] = $Matches[2].Trim('"').Trim("'")
  }
 }
 if (-not $values.ContainsKey('SUPABASE_URL') -or -not $values.ContainsKey('SUPABASE_PUBLISHABLE_KEY')) { return @() }
 return @("--dart-define=SUPABASE_URL=$($values['SUPABASE_URL'])", "--dart-define=SUPABASE_PUBLISHABLE_KEY=$($values['SUPABASE_PUBLISHABLE_KEY'])")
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
 web { Set-Location apps/ipad_app; Invoke-CheckedCommand flutter (@('run','-d','chrome') + (Get-SupabaseDartDefines)) }
 tv { Set-Location apps/tv_app; $flutterArgs=@('run'); if($Device){ $flutterArgs=@('run','-d',$Device) }; Invoke-CheckedCommand flutter ($flutterArgs + (Get-SupabaseDartDefines)) }
 apk { Set-Location apps/tv_app; Invoke-CheckedCommand flutter (@('build','apk','--debug') + (Get-SupabaseDartDefines)) }
 buildWeb { Set-Location apps/ipad_app; Invoke-CheckedCommand flutter (@('build','web') + (Get-SupabaseDartDefines)) }
 }
} finally { Pop-Location }

