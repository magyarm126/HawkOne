
param(
    [switch]$Watch
)

$Source = Join-Path $PSScriptRoot "addon"

$AddOns = "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns"

$Target = Join-Path $AddOns "HawkOne"

function Sync-Addon {
    if (!(Test-Path $Source)) {
        Write-Host "ERROR: Addon source folder not found." -ForegroundColor Red
        return
    }

    New-Item -ItemType Directory -Force -Path $Target | Out-Null

    Get-ChildItem $Source -Recurse -File | ForEach-Object {
        $Relative = $_.FullName.Substring($Source.Length).TrimStart('\')
        $Destination = Join-Path $Target $Relative
        $DestinationDir = Split-Path $Destination

        New-Item -ItemType Directory -Force -Path $DestinationDir | Out-Null
        Copy-Item $_.FullName $Destination -Force
    }

    Write-Host "[HawkOne] Synced successfully!" -ForegroundColor Green
}

if ($Watch) {
    Write-Host "HawkOne WATCH MODE enabled. Press Ctrl+C to stop."

    $LastState = ""

    while ($true) {
        $State = (
            Get-ChildItem $Source -Recurse -File |
            ForEach-Object {
                "$($_.FullName):$($_.LastWriteTimeUtc.Ticks):$($_.Length)"
            }
        ) -join "|"

        if ($State -ne $LastState) {
            Sync-Addon
            $LastState = $State
        }

        Start-Sleep -Milliseconds 500
    }
}
else {
    Write-Host "HawkOne MANUAL SYNC"
    Sync-Addon
}
