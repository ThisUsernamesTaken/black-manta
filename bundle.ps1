# =============================================================================
# BTC Bias Engine — Bundle Script
# =============================================================================
# Creates a clean, SECRET-FREE copy of the engine ready for deployment.
#
# Usage (run from any PowerShell):
#   .\deploy\bundle.ps1
#   .\deploy\bundle.ps1 -OutputDir "D:\Backups"
#
# Output: A folder + .zip at the specified location containing everything
# needed to install on a fresh machine. NO secrets, NO logs, NO data.
# =============================================================================

param(
    [string]$OutputDir = "C:\Trading\btc-bias-engine\deploy",
    [string]$BundleName = "btc-bias-engine-deploy"
)

$ErrorActionPreference = "Stop"
$SourceDir = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)

Write-Host ""
Write-Host "Bundling BTC Bias Engine for deployment..." -ForegroundColor Cyan
Write-Host "  Source: $SourceDir" -ForegroundColor Gray
Write-Host ""

$DestDir = Join-Path $OutputDir $BundleName

# Clean previous bundle
if (Test-Path $DestDir) {
    Remove-Item -Recurse -Force $DestDir
}
New-Item -ItemType Directory -Path $DestDir | Out-Null

# ── Core Python files (the engine) ─────────────────────────────────────────
$coreFiles = @(
    "main.py",
    "polymarket_copy_engine.py",
    "kalshi_client.py",
    "config.py",
    "models.py",
    "indicators.py",
    "ta_module.py",
    "whale_monitor.py",
    "signal_logger.py",
    "signal_fusion.py",
    "signal_intelligence.py",
    "polymarket_stream.py",
    "polymarket_features.py",
    "copy_trading_stream.py",
    "copy_trading_features.py",
    "ws_client.py",
    "bias_engine.py",
    "hft_engine.py",
    "aggregator.py",
    "consensus.py",
    "config_phase3.py",
    "fetch_history.py",
    "position_manager.py",
    "regime_detector.py",
    "strategy_index.py"
)

$copied = 0
foreach ($f in $coreFiles) {
    $src = Join-Path $SourceDir $f
    if (Test-Path $src) {
        Copy-Item $src (Join-Path $DestDir $f)
        $copied++
    }
}
Write-Host "  Copied $copied Python source files" -ForegroundColor Green

# ── Config templates (NO secrets) ──────────────────────────────────────────
$configFiles = @(
    ".env.example",
    "user_config.example.py",
    "requirements.txt",
    ".gitignore"
)

foreach ($f in $configFiles) {
    $src = Join-Path $SourceDir $f
    if (Test-Path $src) {
        Copy-Item $src (Join-Path $DestDir $f)
    }
}
Write-Host "  Copied config templates" -ForegroundColor Green

# ── Documentation ──────────────────────────────────────────────────────────
$docFiles = @(
    "README.md",
    "ENGINE_OVERVIEW.md",
    "kalshi_claude_instructional.md"
)

foreach ($f in $docFiles) {
    $src = Join-Path $SourceDir $f
    if (Test-Path $src) {
        Copy-Item $src (Join-Path $DestDir $f)
    }
}
Write-Host "  Copied documentation" -ForegroundColor Green

# ── Installer script ──────────────────────────────────────────────────────
$installerSrc = Join-Path $SourceDir "deploy\install.ps1"
if (Test-Path $installerSrc) {
    Copy-Item $installerSrc (Join-Path $DestDir "install.ps1")
    Write-Host "  Copied installer script" -ForegroundColor Green
}

# ── Create empty data directory ────────────────────────────────────────────
New-Item -ItemType Directory -Path (Join-Path $DestDir "data") | Out-Null
# Add a placeholder so git tracks the empty dir
"# This directory is created by the engine at runtime.`n# Logs, databases, and wallet score cache go here." | Out-File (Join-Path $DestDir "data\.gitkeep") -Encoding utf8
Write-Host "  Created empty data/ directory" -ForegroundColor Green

# ── Verify NO secrets leaked ──────────────────────────────────────────────
Write-Host ""
Write-Host "  Security check..." -ForegroundColor Yellow
$dangerFiles = @(".env", "user_config.py", "*.pem", "*.key")
$leaked = $false
foreach ($pattern in $dangerFiles) {
    $found = Get-ChildItem -Path $DestDir -Filter $pattern -Recurse -ErrorAction SilentlyContinue
    if ($found) {
        Write-Host "  WARNING: Found potential secret file: $($found.Name)" -ForegroundColor Red
        $leaked = $true
    }
}
# Also scan for hardcoded keys in Python files
$pyFiles = Get-ChildItem -Path $DestDir -Filter "*.py" -Recurse
foreach ($pyf in $pyFiles) {
    $content = Get-Content $pyf.FullName -Raw
    if ($content -match "KALSHI_API_KEY\s*=\s*[`"'][0-9a-f-]{36}") {
        Write-Host "  WARNING: Hardcoded API key found in $($pyf.Name)!" -ForegroundColor Red
        $leaked = $true
    }
    if ($content -match "BEGIN RSA PRIVATE KEY") {
        Write-Host "  WARNING: RSA private key found in $($pyf.Name)!" -ForegroundColor Red
        $leaked = $true
    }
}
if (-not $leaked) {
    Write-Host "  OK: No secrets detected in bundle" -ForegroundColor Green
}

# ── Create ZIP ─────────────────────────────────────────────────────────────
$zipPath = "$DestDir.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath }
Compress-Archive -Path $DestDir -DestinationPath $zipPath
$zipSize = [math]::Round((Get-Item $zipPath).Length / 1KB, 1)
Write-Host ""
Write-Host "  Created: $zipPath ($zipSize KB)" -ForegroundColor Green

# ── Summary ────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Bundle Complete!" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Folder: $DestDir" -ForegroundColor White
Write-Host "  ZIP:    $zipPath" -ForegroundColor White
Write-Host ""
Write-Host "  To deploy on a new machine:" -ForegroundColor Yellow
Write-Host "    1. Copy the ZIP to the new machine" -ForegroundColor Gray
Write-Host "    2. Extract to C:\Trading\btc-bias-engine" -ForegroundColor Gray
Write-Host "    3. Open Admin PowerShell" -ForegroundColor Gray
Write-Host "    4. cd C:\Trading\btc-bias-engine" -ForegroundColor Gray
Write-Host "    5. .\install.ps1" -ForegroundColor Gray
Write-Host ""
Write-Host "  The installer will ask for your Kalshi API key and private key." -ForegroundColor Gray
Write-Host "  No secrets are stored in the bundle." -ForegroundColor Gray
Write-Host ""
