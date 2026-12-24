# Download Maven into tools/ and verify it against a pinned SHA-512 checksum.
param(
    [string]$Url = 'https://repo1.maven.org/maven2/org/apache/maven/apache-maven/3.9.9/apache-maven-3.9.9-bin.zip'
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$sha512 = '8beac8d11ef208f1e2a8df0682b9448a9a363d2ad13ca74af43705549e72e74c9378823bf689287801cbbfc2f6ea9596201d19ccacfdfb682ee8a2ff4c4418ba'

$target = Join-Path $PSScriptRoot 'apache-maven-3.9.9'
$work = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())

try {
    if (Test-Path -LiteralPath $target) { throw "$target already exists but is incomplete. Remove it and try again." }
    New-Item -ItemType Directory -Path $work | Out-Null
    $zip = Join-Path $work 'maven.zip'

    Write-Host 'Downloading Maven 3.9.9 (first use only)...'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $Url -OutFile $zip -UseBasicParsing
    if ((Get-FileHash -LiteralPath $zip -Algorithm SHA512).Hash -ne $sha512) { throw 'Checksum does not match; the download was discarded.' }

    Expand-Archive -LiteralPath $zip -DestinationPath $work
    # Copy rather than move, because the temp folder may be on another drive
    Copy-Item -LiteralPath (Join-Path $work 'apache-maven-3.9.9') -Destination $target -Recurse
    Write-Host 'Maven is ready.'
} catch {
    Write-Host "Could not set up Maven: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
} finally {
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}
exit 0
