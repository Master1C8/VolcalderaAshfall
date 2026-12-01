param([Parameter(Mandatory=$true)][string]$Case,
      [Parameter(Mandatory=$true)][string]$Resources,
      [string]$Mode = "normal")
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
. (Join-Path $Resources "InstallerCore.ps1")
if ($Mode -eq "crash") {
    Install-Ashfall $Case $Resources -DidWrite { param($Index) if ($Index -eq 7) { [Environment]::Exit(79) } }
    throw "Forced interruption did not run"
}
$config = Read-JsonFile (Join-Path $Resources "PackageConfig.json")
$files = Get-HashMap $config.files
$originals = Get-HashMap $config.originals
$state = Join-Path $Case ".vnrevival-ashfall"
$pending = Join-Path $state "pending"
$receipt = Join-Path $state "installed.json"
$protected = @("game/saves/keep.bin", "game/tl/es/keep.rpy", "game/mods/another-mod.txt")
$protectedHashes = @{}
$originalProtection = @{}
foreach ($name in $originals.Keys) { $originalProtection[$name] = Get-ReadOnly (Get-SafePath $Case $name) }
foreach ($name in $protected) { $protectedHashes[$name] = Get-FileDigest (Get-SafePath $Case $name) }
function Assert-Files([bool]$Installed) {
    foreach ($name in $files.Keys) {
        $want = if ($Installed) { $files[$name] } elseif ($originals.ContainsKey($name)) { $originals[$name] } else { "" }
        if ((Get-FileDigest (Get-SafePath $Case $name)) -cne $want) { throw "Unexpected installed file state: $name" }
    }
    foreach ($name in $originals.Keys) {
        if ((Get-ReadOnly (Get-SafePath $Case $name)) -ne $originalProtection[$name]) { throw "Read-only protection changed: $name" }
    }
    foreach ($name in $protected) {
        if ((Get-FileDigest (Get-SafePath $Case $name)) -cne $protectedHashes[$name]) { throw "Unrelated file changed: $name" }
    }
}
Assert-Files $false
try {
    Install-Ashfall $Case $Resources -DidWrite { param($Index) if ($Index -eq 3) { throw "test injected failure" } }
    throw "Expected rollback"
} catch { if ($_.Exception.Message -ne "test injected failure") { throw } }
Assert-Files $false
if (Test-Path -LiteralPath $pending) { throw "Failed rollback left a pending journal" }
Write-Output "Failure after three writes rolled back every file"

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Case $Case -Resources $Resources -Mode crash
if ($LASTEXITCODE -ne 79 -or -not (Test-Path -LiteralPath $pending)) { throw "Crash checkpoint absent." }
$app = Split-Path -Parent $Resources
$statusFile = Join-Path $Case "qa-installer-status.txt"
$pathFile = Join-Path $Case "qa-installer-game-path.txt"
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Resources "install.ps1") -BaseDirectory $app -StatusFile $statusFile -GamePathFile $pathFile -GamePath $Case
if ($LASTEXITCODE -ne 0) { throw (Get-Content -LiteralPath $statusFile -Raw) }
if ((Get-Content -LiteralPath $pathFile -Raw) -cne $Case) { throw "Windows launch path mismatch" }
Assert-Files $true
if (Test-Path -LiteralPath $pending) { throw "Recovered transaction did not commit" }
Write-Output "Packaged Windows flow recovered and installed every payload file"

$receiptHash = Get-FileDigest $receipt
$receiptTime = (Get-Item -LiteralPath $receipt -Force).LastWriteTimeUtc
Install-Ashfall $Case $Resources
if ((Get-FileDigest $receipt) -cne $receiptHash -or (Get-Item -LiteralPath $receipt -Force).LastWriteTimeUtc -ne $receiptTime) {
    throw "Repeat attempted new writes"
}
Assert-Files $true
Write-Output "Second installation was a no-op"

Install-Ashfall $Case $Resources -Restore
Assert-Files $false
if (Test-Path -LiteralPath $receipt) { throw "Restore retained installed ownership" }
Write-Output "Restored three original scripts and removed only owned overlay files"

$added = @($files.Keys | Sort-Object | Where-Object { -not $originals.ContainsKey($_) })[0]
$foreign = Get-SafePath $Case $added
[IO.File]::WriteAllText($foreign, "foreign")
try {
    Install-Ashfall $Case $Resources
    throw "Installer accepted a foreign file"
} catch { if ($_.Exception.Message -notlike "*another mod*") { throw } }
if ([IO.File]::ReadAllText($foreign) -cne "foreign") { throw "Foreign file altered" }
[IO.File]::Delete($foreign)
Assert-Files $false
Write-Output "Rejected foreign files without modifying protected data"
