param(
    [Parameter(Mandatory = $true)][string]$BaseDirectory,
    [Parameter(Mandatory = $true)][string]$StatusFile,
    [Parameter(Mandatory = $true)][string]$GamePathFile,
    [string]$GamePath = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
function Write-Status([string]$Message) {
    [IO.File]::WriteAllText($StatusFile, $Message, [Text.UTF8Encoding]::new($false))
}

function Resolve-GameFolder([string]$Candidate) {
    if ([string]::IsNullOrWhiteSpace($Candidate)) { return $null }
    try { $full = [IO.Path]::GetFullPath($Candidate) } catch { return $null }
    if (-not (Test-Path -LiteralPath $full -PathType Container)) { return $null }
    if ((Test-Path -LiteralPath (Join-Path $full "AshfallGame.exe") -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path $full "game/script_version.txt") -PathType Leaf)) { return $full }
    return $null
}

function Find-GameFolder([string]$RequestedPath) {
    $resolved = Resolve-GameFolder $RequestedPath
    if ($null -ne $resolved -or $RequestedPath) { return $resolved }

    $steamRoots = [Collections.Generic.List[string]]::new()
    foreach ($registryPath in @(
        "HKCU:\Software\Valve\Steam",
        "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam",
        "HKLM:\SOFTWARE\Valve\Steam"
    )) {
        try {
            $properties = Get-ItemProperty -LiteralPath $registryPath -ErrorAction Stop
            $value = $null
            foreach ($propertyName in @("SteamPath", "InstallPath")) {
                $property = $properties.PSObject.Properties[$propertyName]
                if ($null -ne $property -and -not [string]::IsNullOrWhiteSpace([string]$property.Value)) {
                    $value = [string]$property.Value
                    break
                }
            }
            if (-not [string]::IsNullOrWhiteSpace($value)) { $steamRoots.Add([string]$value) }
        } catch { }
    }
    if (${env:ProgramFiles(x86)}) { $steamRoots.Add((Join-Path ${env:ProgramFiles(x86)} "Steam")) }
    if ($env:ProgramFiles) { $steamRoots.Add((Join-Path $env:ProgramFiles "Steam")) }

    $libraryRoots = [Collections.Generic.List[string]]::new()
    foreach ($steamRoot in $steamRoots) {
        if ([string]::IsNullOrWhiteSpace($steamRoot)) { continue }
        $libraryRoots.Add($steamRoot)
        $vdf = Join-Path $steamRoot "steamapps\libraryfolders.vdf"
        if (Test-Path -LiteralPath $vdf -PathType Leaf) {
            $contents = Get-Content -LiteralPath $vdf -Raw
            foreach ($match in [regex]::Matches($contents, '"path"\s+"([^"]+)"')) {
                $libraryRoots.Add($match.Groups[1].Value.Replace("\\", "\"))
            }
        }
    }

    $candidates = [Collections.Generic.List[string]]::new()
    foreach ($library in $libraryRoots) {
        $candidates.Add((Join-Path $library "steamapps\common\Volcaldera Ashfall Demo"))
    }

    foreach ($candidate in $candidates) {
        $resolved = Resolve-GameFolder $candidate
        if ($null -ne $resolved) { return $resolved }
    }
    return $null
}


. (Join-Path $PSScriptRoot "InstallerCore.ps1")
try {
    $root = Find-GameFolder $GamePath
    if ($null -eq $root) {
        Write-Status "Volcaldera Ashfall Demo was not found. Choose the demo folder."
        exit 2
    }
    $running = Get-Process -Name AshfallGame -ErrorAction SilentlyContinue
    foreach ($gameProcess in $running) {
        if (-not $gameProcess.Path -or $gameProcess.Path -eq (Join-Path $root "AshfallGame.exe")) {
            throw "Close Volcaldera Ashfall Demo before installing the translation."
        }
    }
    Write-Status "Installing all 28 languages."
    $resources = Join-Path $BaseDirectory "Resources"
    Install-Ashfall $root $resources
    [IO.File]::WriteAllText($GamePathFile, $root, [Text.UTF8Encoding]::new($false))
    Write-Status "All 28 languages installed."
    exit 0
} catch {
    Write-Status $_.Exception.Message
    exit 1
}
