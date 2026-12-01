# Transactional overlay adapter for the Stardew installer shell.
Set-StrictMode -Version Latest

if (-not ('AshfallFileMove' -as [type])) {
    Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
public static class AshfallFileMove {
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    public static extern bool MoveFileEx(string from, string to, int flags);
}
'@
}

function Read-JsonFile([string]$File) {
    return Get-Content -LiteralPath $File -Raw -Encoding UTF8 | ConvertFrom-Json
}

function Get-FileKind([string]$Path) {
    $entry = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($null -eq $entry) { return "" }
    if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked path is not supported: $Path" }
    if ($entry.PSIsContainer) { return "directory" }
    return "file"
}

function Get-SafePath([string]$Base, [string]$Relative) {
    $result = $Base
    $parts = $Relative.Split('/')
    for ($i = 0; $i -lt $parts.Count; $i++) {
        $part = $parts[$i]
        if ($part -cnotmatch '^[A-Za-z0-9_.-]+$' -or $part -in @('.', '..') -or $part.EndsWith('.')) {
            throw "Unsafe file path: $Relative"
        }
        $result = Join-Path $result $part
        $kind = Get-FileKind $result
        if ($i -lt ($parts.Count - 1) -and $kind -eq "file") { throw "Expected a directory: $result" }
    }
    return $result
}

function Get-FileDigest([string]$Path) {
    $kind = Get-FileKind $Path
    if ($kind -eq "") { return "" }
    if ($kind -ne "file") { throw "Expected a regular file: $Path" }
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-BytesDigest([byte[]]$Bytes) {
    $algorithm = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($algorithm.ComputeHash($Bytes)).Replace('-', '').ToLowerInvariant() }
    finally { $algorithm.Dispose() }
}

function Set-AtomicBytes([string]$Destination, [byte[]]$Bytes) {
    $parent = Split-Path -Parent $Destination
    [void][IO.Directory]::CreateDirectory($parent)
    $staged = Join-Path $parent (".ashfall-write-" + [guid]::NewGuid().ToString("N"))
    $readOnly = (Get-FileKind $Destination) -eq "file" -and (Get-ReadOnly $Destination)
    try {
        [IO.File]::WriteAllBytes($staged, $Bytes)
        if ($readOnly) { Set-ReadOnly $Destination $false }
        if (-not [AshfallFileMove]::MoveFileEx($staged, $Destination, 9)) {
            $reason = [ComponentModel.Win32Exception]::new([Runtime.InteropServices.Marshal]::GetLastWin32Error())
            throw "Could not replace $Destination. $($reason.Message)"
        }
    } finally {
        if ($readOnly -and [IO.File]::Exists($Destination)) { Set-ReadOnly $Destination $true }
        if ([IO.File]::Exists($staged)) { [IO.File]::Delete($staged) }
    }
}

function Get-ReadOnly([string]$Path) {
    return [bool]([IO.File]::GetAttributes($Path) -band [IO.FileAttributes]::ReadOnly)
}

function Set-ReadOnly([string]$Path, [bool]$ReadOnly) {
    $attributes = [IO.File]::GetAttributes($Path)
    $flag = [IO.FileAttributes]::ReadOnly
    if ($ReadOnly -and -not ($attributes -band $flag)) {
        $changed = ($attributes -band (-bnot [IO.FileAttributes]::Normal)) -bor $flag
        [IO.File]::SetAttributes($Path, $changed)
    }
    if (-not $ReadOnly -and ($attributes -band $flag)) {
        $changed = $attributes -band (-bnot $flag)
        if (-not $changed) { $changed = [IO.FileAttributes]::Normal }
        [IO.File]::SetAttributes($Path, $changed)
    }
}

function Copy-Verified([string]$Source, [string]$Hash, [string]$Destination) {
    if ((Get-FileKind $Source) -ne "file") { throw "Backup or installer file missing: $Source" }
    $bytes = [IO.File]::ReadAllBytes($Source)
    if ((Get-BytesDigest $bytes) -cne $Hash) { throw "File integrity check failed: $Source" }
    Set-AtomicBytes $Destination $bytes
}

function Encode-Json($Value) {
    return ,([Text.UTF8Encoding]::new($false).GetBytes((ConvertTo-Json -InputObject $Value -Depth 8 -Compress)))
}

function Get-HashMap($Object) {
    $result = @{}
    foreach ($property in $Object.PSObject.Properties) {
        if ($property.Name -cnotmatch '^game/' -or [string]$property.Value -cnotmatch '^[0-9a-f]{64}$') {
            throw "Invalid localization path or hash: $($property.Name)"
        }
        $result.Add($property.Name, [string]$property.Value)
    }
    return $result
}

function Set-Change($Change, [string]$Root, [string]$Pending, [bool]$Rollback) {
    $target = Get-SafePath $Root $Change.path
    $current = Get-FileDigest $target
    $wanted = if ($Rollback) { $Change.before } else { $Change.after }
    $protection = if ($Rollback) { $Change.beforeReadOnly } else { $Change.afterReadOnly }
    if ($current -ceq $wanted) {
        if ($wanted) { Set-ReadOnly $target $protection }
        return
    }
    $other = if ($Rollback) { $Change.after } else { $Change.before }
    if ($current -cne $other) { throw "File changed while the installer was running: $($Change.path)" }
    if (-not $wanted) {
        $previousProtection = Get-ReadOnly $target
        try {
            if ($previousProtection) { Set-ReadOnly $target $false }
            [IO.File]::Delete($target)
        } catch {
            if ($previousProtection -and [IO.File]::Exists($target)) { Set-ReadOnly $target $true }
            throw
        }
    } else {
        $area = if ($Rollback) { "before" } else { "after" }
        Copy-Verified (Get-SafePath $Pending "$area/$($Change.path)") $wanted $target
        Set-ReadOnly $target $protection
    }
}

function Restore-Interrupted([string]$Root, [string]$Pending, [string]$Receipt, [hashtable]$Files) {
    $kind = Get-FileKind $Pending
    if (-not $kind) { return }
    if ($kind -ne "directory") { throw "Invalid interruption journal directory." }
    $journal = Read-JsonFile (Get-SafePath $Pending "journal.json")
    if ($journal.previous -ceq $journal.next -or $journal.previous -cnotmatch '^([0-9a-f]{64})?$' -or
        $journal.next -cnotmatch '^([0-9a-f]{64})?$' -or $journal.changes.Count -lt 1) {
        throw "Invalid interruption journal."
    }
    $seen = @{}
    foreach ($change in $journal.changes) {
        if (-not $Files.ContainsKey($change.path) -or $seen.ContainsKey($change.path) -or $change.before -ceq $change.after -or
            $change.beforeReadOnly -isnot [bool] -or $change.afterReadOnly -isnot [bool] -or
            $change.before -cnotmatch '^([0-9a-f]{64})?$' -or $change.after -cnotmatch '^([0-9a-f]{64})?$') {
            throw "Invalid file operation in the interruption journal."
        }
        $seen.Add($change.path, $true)
    }
    $now = Get-FileDigest $Receipt
    if ($now -ceq $journal.next) {
        foreach ($change in $journal.changes) {
            if ((Get-FileDigest (Get-SafePath $Root $change.path)) -cne $change.after) {
                throw "Committed file has changed: $($change.path)"
            }
        }
    } elseif ($now -ceq $journal.previous) {
        for ($i = $journal.changes.Count - 1; $i -ge 0; $i--) {
            Set-Change $journal.changes[$i] $Root $Pending $true
        }
    } else {
        throw "Installer receipt changed during recovery."
    }
    [IO.Directory]::Delete($Pending, $true)
}

function Install-Ashfall([string]$Root, [string]$Resources, [switch]$Restore, [scriptblock]$DidWrite = {}) {
    if ((Get-FileKind $Root) -ne "directory" -or (Get-FileKind (Get-SafePath $Root "AshfallGame.exe")) -ne "file") {
        throw "Select the Volcaldera Ashfall Demo installation folder."
    }
    $config = Read-JsonFile (Get-SafePath $Resources "PackageConfig.json")
    if ($config.schemaVersion -ne 1 -or $config.steamApp -ne 5333400 -or
        $config.steamBuild -ne 26499342 -or $config.localeCount -ne 28) {
        throw "Invalid localization package."
    }
    $files = Get-HashMap $config.files
    $originals = Get-HashMap $config.originals
    $guards = Get-HashMap $config.guards
    if ($files.Count -eq 0 -or $guards.Count -eq 0) { throw "Incomplete localization package." }
    foreach ($key in $originals.Keys) {
        if (-not $files.ContainsKey($key)) { throw "Unexpected original file: $key" }
    }
    foreach ($key in $guards.Keys) {
        if ($files.ContainsKey($key) -or (Get-FileDigest (Get-SafePath $Root $key)) -cne $guards[$key]) {
            throw "Unsupported demo version. Steam build 26499342 is required."
        }
    }
    $common = Split-Path -Parent $Root
    if ((Split-Path -Leaf $common) -eq "common") {
        $acf = Join-Path (Split-Path -Parent $common) "appmanifest_5333400.acf"
        if ((Get-FileKind $acf) -eq "file" -and (Get-Content -LiteralPath $acf -Raw) -notmatch '"buildid"\s*"26499342"') {
            throw "Unsupported Steam build. Install build 26499342."
        }
    }

    $state = Get-SafePath $Root ".vnrevival-ashfall"
    [void][IO.Directory]::CreateDirectory($state)
    $lockPath = Get-SafePath $state "lock"
    $lock = [IO.File]::Open($lockPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    try {
        $receipt = Get-SafePath $state "installed.json"
        $pending = Get-SafePath $state "pending"
        Restore-Interrupted $Root $pending $receipt $files
        $beforeReceipt = Get-FileDigest $receipt
        $previous = $null
        if ($beforeReceipt) {
            $saved = Read-JsonFile $receipt
            $previous = Get-HashMap $saved.files
            if ($saved.build -ne $config.steamBuild -or $previous.Count -ne $files.Count) { throw "Unrecognized installation receipt." }
        } elseif ($Restore) { return }
        $changes = [Collections.Generic.List[object]]::new()
        foreach ($key in ($files.Keys | Sort-Object)) {
            $target = Get-SafePath $Root $key
            $before = Get-FileDigest $target
            $beforeReadOnly = [bool]($before -and (Get-ReadOnly $target))
            $originalReadOnly = $false
            $base = if ($originals.ContainsKey($key)) { $originals[$key] } else { "" }
            $expected = $base
            if ($null -ne $previous) {
                if (-not $previous.ContainsKey($key)) { throw "Unrecognized file in the installation receipt: $key" }
                $expected = $previous[$key]
            }
            if ($before -cne $expected) { throw "File has changed or belongs to another mod: $key" }
            if (-not $Restore -and (Get-FileDigest (Get-SafePath $Resources "Payload/$key")) -cne $files[$key]) {
                throw "Installer file failed SHA-256: $key"
            }
            if ($base) {
                $backup = Get-SafePath $state "originals/$key"
                $backupHash = Get-FileDigest $backup
                if (-not $backupHash -and $null -eq $previous) {
                    Copy-Verified $target $base $backup
                    Set-ReadOnly $backup $beforeReadOnly
                }
                elseif ($backupHash -cne $base) { throw "Original backup is missing or has changed: $key" }
                $originalReadOnly = Get-ReadOnly $backup
            }
            $after = if ($Restore) { $base } else { $files[$key] }
            $afterReadOnly = if ($Restore) { $originalReadOnly } else { $beforeReadOnly }
            if ($before -cne $after) {
                $changes.Add(@{path=$key; before=$before; after=$after;
                              beforeReadOnly=$beforeReadOnly; afterReadOnly=$afterReadOnly})
            }
        }
        if (-not $changes.Count) { return }

        $work = Join-Path $state ("work-" + [guid]::NewGuid().ToString("N"))
        [void][IO.Directory]::CreateDirectory($work)
        try {
            $next = ""
            if (-not $Restore) {
                $ordered = [ordered]@{}
                foreach ($key in ($files.Keys | Sort-Object)) { $ordered[$key] = $files[$key] }
                $nextBytes = Encode-Json ([ordered]@{build=$config.steamBuild; files=$ordered})
                $next = Get-BytesDigest $nextBytes
            }
            foreach ($change in $changes) {
                if ($change.before) {
                    Copy-Verified (Get-SafePath $Root $change.path) $change.before (Get-SafePath $work "before/$($change.path)")
                }
                if ($change.after) {
                    $from = if ($Restore) { Get-SafePath $state "originals/$($change.path)" }
                            else { Get-SafePath $Resources "Payload/$($change.path)" }
                    Copy-Verified $from $change.after (Get-SafePath $work "after/$($change.path)")
                }
            }
            $plan = @{previous=$beforeReceipt; next=$next; changes=$changes.ToArray()}
            Set-AtomicBytes (Join-Path $work "journal.json") (Encode-Json $plan)
            if ((Get-FileDigest $receipt) -cne $beforeReceipt) { throw "Installer state changed during staging." }
            [IO.Directory]::Move($work, $pending)
            try {
                $i = 0
                foreach ($change in $changes) {
                    Set-Change $change $Root $pending $false
                    $i++
                    & $DidWrite $i
                }
                if ($Restore) { [IO.File]::Delete($receipt) }
                else { Set-AtomicBytes $receipt $nextBytes }
                Restore-Interrupted $Root $pending $receipt $files
            } catch {
                $problem = $_
                try { Restore-Interrupted $Root $pending $receipt $files }
                catch { throw "$($problem.Exception.Message) Recovery: $($_.Exception.Message)" }
                throw $problem
            }
        } finally {
            if ([IO.Directory]::Exists($work)) { [IO.Directory]::Delete($work, $true) }
        }
    } finally { $lock.Dispose() }
}
