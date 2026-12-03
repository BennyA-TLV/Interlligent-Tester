param([string]$BackupDir = 'D:\Users\InterlligentTester\WindowsBaseline')
$ErrorActionPreference = 'Stop'
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Run as administrator' }
if (Test-Path $BackupDir) { throw 'Baseline directory already exists; do not overwrite the original baseline.' }
New-Item -ItemType Directory -Path $BackupDir | Out-Null
try {
    $svc = Get-CimInstance Win32_Service -Filter "Name='WinRM'"
    $key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
    $rk = Get-Item $key
    $name = 'LocalAccountTokenFilterPolicy'
    $exists = $rk.GetValueNames() -contains $name
    $token = @{ Exists = $exists; Value = $null; Kind = $null }
    if ($exists) { $token.Value = $rk.GetValue($name); $token.Kind = $rk.GetValueKind($name).ToString() }
    $state = [ordered]@{
        Computer = $env:COMPUTERNAME
        Captured = (Get-Date).ToString('o')
        WinRM = @{ State = $svc.State; StartMode = $svc.StartMode; DelayedAutoStart = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\WinRM' -Name DelayedAutoStart -ErrorAction SilentlyContinue).DelayedAutoStart }
        TokenFilter = $token
        Network = @(Get-NetConnectionProfile | Select-Object Name,InterfaceAlias,InterfaceIndex,NetworkCategory)
        Firewall = @(Get-NetFirewallRule -PolicyStore PersistentStore | Select-Object Name,DisplayName,DisplayGroup,Enabled,Profile,Direction,Action)
        Modules = @(Get-Module -ListAvailable PSWindowsUpdate | Select-Object Name,Version,Path)
        Providers = @(Get-PackageProvider -ListAvailable | Select-Object Name,Version,ProviderPath)
        WSMan = @{}
        WSManReadError = $null
    }
    # Do not start WinRM merely to inspect its configuration.
    try {
        foreach ($p in @('Client\TrustedHosts','Service\Auth\CredSSP')) { $state.WSMan[$p] = (Get-Item "WSMan:\localhost\$p").Value }
        $state.WSMan['Listeners'] = @(Get-ChildItem WSMan:\localhost\Listener | ForEach-Object { Get-ChildItem $_.PSPath | Select-Object Name,Value })
        $state.WSMan['Endpoints'] = @(Get-PSSessionConfiguration | Select-Object Name,Permission,SecurityDescriptorSddl,Enabled)
    } catch { $state.WSManReadError = $_.Exception.Message }
    foreach ($entry in @(@('HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WSMAN','wsman.reg'),@('HKLM\SYSTEM\CurrentControlSet\Services\WinRM','winrm-service.reg'))) {
        & reg.exe export $entry[0] (Join-Path $BackupDir $entry[1]) /y | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Registry export failed: $($entry[0])" }
    }
    & netsh.exe advfirewall export (Join-Path $BackupDir 'firewall.wfw') | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Firewall export failed' }
    $state | ConvertTo-Json -Depth 12 | Set-Content (Join-Path $BackupDir 'baseline.json') -Encoding UTF8
    Write-Host "BACKUP CAPTURED: $BackupDir"
    if ($state.WSManReadError) { Write-Warning "WSMan live inspection incomplete: $($state.WSManReadError)" }
    Write-Host 'No Windows configuration changed. Do not run setup until baseline is reviewed.'
} catch { Write-Error $_; exit 1 }
