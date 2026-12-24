# Format the legacy scratch SSD, but only after confirming it really is that SSD.
# Drive letters can move between drives, so the letter alone is never trusted.
param(
    [char]$DriveLetter = 'E',
    [string]$ExpectedModel = '850 EVO',
    [long]$MinBytes = 480000000000,
    [long]$MaxBytes = 520000000000
)

$ErrorActionPreference = 'Stop'

try {
    $partition = @(Get-Partition -DriveLetter $DriveLetter)
    if ($partition.Count -ne 1) { throw "Expected one partition for ${DriveLetter}:, found $($partition.Count)." }
    $partition = $partition[0]
    $disk = @($partition | Get-Disk)
    if ($disk.Count -ne 1) { throw "Expected one physical disk behind ${DriveLetter}:, found $($disk.Count)." }
    $disk = $disk[0]
    $volume = $partition | Get-Volume

    Write-Host "Drive found at ${DriveLetter}:"
    Write-Host "  Model     : $($disk.FriendlyName)"
    Write-Host "  Serial    : $($disk.SerialNumber)"
    Write-Host "  Disk size : $([math]::Round($disk.Size / 1e9)) GB"
    Write-Host "  Label     : $($volume.FileSystemLabel)"
    Write-Host "  Data used : $([math]::Round(($volume.Size - $volume.SizeRemaining) / 1e9, 1)) GB"
    Write-Host ""

    if ("$($disk.FriendlyName)" -notlike "*$ExpectedModel*") {
        throw "Model does not contain '$ExpectedModel'. This is not the expected drive."
    }
    if ($disk.Size -lt $MinBytes -or $disk.Size -gt $MaxBytes) {
        throw "Disk size is outside the expected 500 GB range."
    }
    if ($disk.IsBoot -or $partition.IsBoot -or $partition.IsSystem -or "${DriveLetter}:" -eq $env:SystemDrive) {
        throw "This drive is in use by the running Windows installation."
    }
} catch {
    Write-Host "[STOPPED] $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Nothing was formatted." -ForegroundColor Yellow
    exit 1
}

Write-Host "WARNING: Everything on ${DriveLetter}: will be permanently erased." -ForegroundColor Yellow
$phrase = "FORMAT $DriveLetter"
if ((Read-Host "Type '$phrase' to continue, or anything else to cancel") -cne $phrase) {
    Write-Host "Formatting cancelled. Nothing was changed." -ForegroundColor Cyan
    exit 2
}

try {
    # Target the partition checked above, not the drive letter
    Format-Volume -Partition $partition -FileSystem NTFS -NewFileSystemLabel 'SCRATCH' -Confirm:$false | Out-Null
    Write-Host "  [OK] ${DriveLetter}: formatted as SCRATCH" -ForegroundColor Green
} catch {
    Write-Host "[FAILED] Format did not complete: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

try {
    foreach ($name in 'DaVinci_Cache', 'Adobe_Scratch', 'Temp_Downloads', 'Build_Cache') {
        $dir = New-Item -ItemType Directory -Path "${DriveLetter}:\$name" -Force
        Write-Host "  [OK] Ready: $($dir.FullName)" -ForegroundColor Cyan
    }
} catch {
    Write-Host "[FAILED] Drive was formatted, but creating folders failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

Write-Host "`nDrive ${DriveLetter}: is ready for scratch and cache use." -ForegroundColor Green
exit 0
