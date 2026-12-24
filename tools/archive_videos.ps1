# Archive inactive/completed video folders from J:\Videos to F:\Videos\Archive
param(
    [string]$SourceBase = "J:\Videos",
    [string]$DestBase = "F:\Videos\Archive"
)

$ErrorActionPreference = 'Stop'

# Lists every file under a folder. Any unreadable item throws, so nothing is silently missed.
function Get-SourceFiles([string]$Root) {
    $items = @(Get-ChildItem -LiteralPath $Root -Recurse -Force)
    $links = @($items | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint })
    if ($links.Count -gt 0) { throw "Contains a link or cloud placeholder: $($links[0].FullName)" }
    $items | Where-Object { -not $_.PSIsContainer }
}

function Get-ArchivePath([string]$FilePath, [string]$SrcRoot, [string]$DstRoot) {
    Join-Path $DstRoot $FilePath.Substring($SrcRoot.Length).TrimStart('\', '/')
}

# Throws unless every source file has an archived copy of the same size (and content, with -Hash).
function Assert-Archived($Files, [string]$SrcRoot, [string]$DstRoot, [switch]$Hash) {
    foreach ($file in $Files) {
        $copy = Get-ArchivePath $file.FullName $SrcRoot $DstRoot
        if (-not (Test-Path -LiteralPath $copy -PathType Leaf)) { throw "Missing from archive: $copy" }
        if ((Get-Item -LiteralPath $copy -Force).Length -ne $file.Length) { throw "Size differs: $copy" }
        if ($Hash) {
            $a = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
            $b = (Get-FileHash -LiteralPath $copy -Algorithm SHA256).Hash
            if (-not $a -or $a -ne $b) { throw "Content differs: $copy" }
        }
    }
}

if (-not (Test-Path -LiteralPath $destBase)) {
    New-Item -ItemType Directory -Path $destBase -Force | Out-Null
    Write-Host "Created destination folder: $destBase" -ForegroundColor Cyan
}

# Folders to archive
$archiveFolders = @() # personal folder names removed from history

Write-Host "================================================================================"
Write-Host "             ARCHIVING INACTIVE VIDEO FOLDERS (J: -> F:)"
Write-Host "================================================================================"
Write-Host "Source:      $sourceBase"
Write-Host "Destination: $destBase"
Write-Host "Folders to archive: $($archiveFolders.Count) folders"
Write-Host "Folders not in the list are left untouched."
Write-Host "================================================================================"
Write-Host ""

$completedFolders = @()

foreach ($folderName in $archiveFolders) {
    $src = Join-Path $sourceBase $folderName
    $dst = Join-Path $destBase $folderName

    if (-not (Test-Path -LiteralPath $src)) {
        Write-Host "Skipping '$folderName' (does not exist on source)" -ForegroundColor Yellow
        continue
    }

    Write-Host "`n>>> Processing: $folderName ..." -ForegroundColor Green
    
    # Use Robocopy for high-speed multi-threaded transfer with resume capability
    & robocopy $src $dst /E /XJ /R:2 /W:2 /MT:8 /NP
    if ($LASTEXITCODE -ge 8) {
        Write-Host "  [FAILED] Robocopy reported errors (exit code $LASTEXITCODE)" -ForegroundColor Red
        continue
    }

    try {
        $srcRoot = (Get-Item -LiteralPath $src -Force).FullName
        $files = @(Get-SourceFiles $srcRoot)
        Assert-Archived $files $srcRoot $dst
        Write-Host "  [COPIED] All $($files.Count) files present with matching sizes" -ForegroundColor Green
        $completedFolders += $folderName
    } catch {
        Write-Host "  [WARNING] $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host "`n================================================================================"
Write-Host "Copied and size-checked $($completedFolders.Count) of $($archiveFolders.Count) folders."
Write-Host "================================================================================"

if ($completedFolders.Count -eq 0) {
    Write-Host "No folders are eligible for deletion."
    exit 1
}

Write-Host "`nDelete the originals of these folders from ${sourceBase}?"
$completedFolders | ForEach-Object { Write-Host "  - $_" }
Write-Host "Each folder is first compared by SHA-256, which reads every file on both drives and can take hours."
if ((Read-Host "Type DELETE to continue, or anything else to keep the originals") -cne 'DELETE') {
    Write-Host "Originals kept on $sourceBase." -ForegroundColor Cyan
    exit 0
}

$problems = 0
foreach ($folderName in $completedFolders) {
    $src = Join-Path $sourceBase $folderName
    $dst = Join-Path $destBase $folderName
    Write-Host "`nVerifying contents: $folderName ..."
    $deleted = 0
    try {
        $srcRoot = (Get-Item -LiteralPath $src -Force).FullName
        $files = @(Get-SourceFiles $srcRoot)
        Assert-Archived $files $srcRoot $dst -Hash

        # Delete only the files just verified, so anything added meanwhile survives
        foreach ($file in $files) {
            $now = Get-Item -LiteralPath $file.FullName -Force
            if ($now.Length -ne $file.Length -or $now.LastWriteTimeUtc -ne $file.LastWriteTimeUtc) {
                throw "Changed during verification: $($file.FullName)"
            }
            Remove-Item -LiteralPath $file.FullName -Force
            $deleted++
        }

        # Remove folders deepest first; a folder that is not empty raises an error
        Get-ChildItem -LiteralPath $srcRoot -Recurse -Force -Directory |
            Sort-Object { $_.FullName.Length } -Descending |
            ForEach-Object { [IO.Directory]::Delete($_.FullName, $false) }
        [IO.Directory]::Delete($srcRoot, $false)
        Write-Host "  [OK] Verified and deleted $deleted files" -ForegroundColor Green
    } catch {
        $problems++
        Write-Host "  [STOPPED] $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "  $deleted verified files were deleted; everything else in this folder was kept." -ForegroundColor Yellow
    }
}

if ($problems -gt 0) {
    Write-Host "`n$problems folder(s) were not fully removed. See the messages above." -ForegroundColor Red
    exit 1
}
Write-Host "`nAll originals verified and deleted." -ForegroundColor Green
exit 0
