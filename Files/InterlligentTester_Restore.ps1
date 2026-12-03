param([string]$BackupDir = 'D:\Users\InterlligentTester\WindowsBaseline')
$ErrorActionPreference = 'Stop'
$b = Get-Content -LiteralPath (Join-Path $BackupDir 'baseline.json') -Raw | ConvertFrom-Json
if ($b.Computer -ne $env:COMPUTERNAME) { throw 'Baseline belongs to another computer' }
$s = Get-CimInstance Win32_Service -Filter "Name='WinRM'"
[pscustomobject]@{Setting='WinRM state';Before=$b.WinRM.State;Current=$s.State}
[pscustomobject]@{Setting='WinRM startup';Before=$b.WinRM.StartMode;Current=$s.StartMode}
$key = Get-Item 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
$n = 'LocalAccountTokenFilterPolicy'
[pscustomobject]@{Setting=$n;Before=$(if($b.TokenFilter.Exists){$b.TokenFilter.Value}else{'Absent'});Current=$(if($key.GetValueNames() -contains $n){$key.GetValue($n)}else{'Absent'})}
Write-Host 'Original network profiles:'
$b.Network | Format-Table
Write-Host 'Current network profiles:'
Get-NetConnectionProfile | Select-Object Name,InterfaceAlias,InterfaceIndex,NetworkCategory | Format-Table
Write-Host 'PREVIEW ONLY: no restore performed. Full restore requires baseline review.'
