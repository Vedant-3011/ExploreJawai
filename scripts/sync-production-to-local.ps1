# Import production backup into local WordPress (after downloading to deploy/local-sync/).
# Requires: WP-CLI (wp) on PATH, local wp-config.php, local DB created.
param(
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$SyncDir = "",
    [string]$LocalUrl = "http://explore-jawai.test",
    [string]$ProductionUrl = "https://explorejawai.com"
)

$ErrorActionPreference = "Stop"
if (-not $SyncDir) {
    $SyncDir = Join-Path $ProjectRoot "deploy\local-sync"
}
$WpPath = Join-Path $ProjectRoot "public_html"
$DbFile = Join-Path $SyncDir "database.sql"
$UploadsTar = Join-Path $SyncDir "uploads.tar.gz"
$PluginsTar = Join-Path $SyncDir "plugins.tar.gz"

foreach ($path in @($WpPath, $DbFile)) {
    if (-not (Test-Path $path)) {
        Write-Error "Missing: $path — download backup from server backups/latest/ into deploy/local-sync/ first. See OFFICE-CHECKLIST.md"
    }
}

$wp = Get-Command wp -ErrorAction SilentlyContinue
if (-not $wp) {
    Write-Error "WP-CLI (wp) not found. Install from https://wp-cli.org/ or use Laragon's wp."
}

Push-Location $WpPath
try {
    Write-Host "Importing database..."
    & wp db import $DbFile --allow-root 2>$null
    if ($LASTEXITCODE -ne 0) {
        & wp db import $DbFile
    }

    if (Test-Path $UploadsTar) {
        Write-Host "Extracting uploads..."
        $uploadsDest = Join-Path $WpPath "wp-content\uploads"
        New-Item -ItemType Directory -Force -Path $uploadsDest | Out-Null
        tar -xzf $UploadsTar -C (Join-Path $WpPath "wp-content")
    } else {
        Write-Warning "No uploads.tar.gz — media may be missing locally."
    }

    if (Test-Path $PluginsTar) {
        Write-Host "Extracting plugins..."
        tar -xzf $PluginsTar -C (Join-Path $WpPath "wp-content")
    } else {
        Write-Warning "No plugins.tar.gz — install plugins locally or copy from production."
    }

    Write-Host "Replacing URLs: $ProductionUrl -> $LocalUrl"
    & wp search-replace $ProductionUrl $LocalUrl --all-tables --allow-root 2>$null
    if ($LASTEXITCODE -ne 0) {
        & wp search-replace $ProductionUrl $LocalUrl --all-tables
    }
    $httpProd = $ProductionUrl -replace '^https','http'
    $httpLocal = $LocalUrl -replace '^https','http'
    if ($httpProd -ne $ProductionUrl) {
        & wp search-replace $httpProd $httpLocal --all-tables --allow-root 2>$null
    }

    & wp rewrite flush --allow-root 2>$null
    Write-Host "Local sync complete. Open $LocalUrl and log in."
} finally {
    Pop-Location
}