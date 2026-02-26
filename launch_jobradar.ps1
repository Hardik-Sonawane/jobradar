# ============================================
# JobRadar Launcher - One Click Setup
# By Sarthak | Run this from anywhere
# ============================================

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "   JOBRADAR LAUNCHER" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# ---- CONFIG (change if needed) ----
$backendPath = "C:\jobradar\backend"
$mobilePath  = "C:\jobradar\mobile"
$sdkPath     = "$env:USERPROFILE\AppData\Local\Android\Sdk\emulator"
# -----------------------------------

# STEP 1 — Find AVD name automatically
Write-Host "[1/4] Finding emulator..." -ForegroundColor Yellow
$avdList = & "$sdkPath\emulator.exe" -list-avds 2>&1
$avdName = ($avdList | Where-Object { $_ -match '\S' } | Select-Object -First 1).Trim()

if (-not $avdName) {
    Write-Host "ERROR: No emulator found. Create one in Android Studio first." -ForegroundColor Red
    pause
    exit
}

Write-Host "Found AVD: $avdName" -ForegroundColor Green

# STEP 2 — Launch emulator in background
Write-Host "[2/4] Starting emulator..." -ForegroundColor Yellow
Start-Process -FilePath "$sdkPath\emulator.exe" -ArgumentList "-avd $avdName" -WindowStyle Normal

# STEP 3 — Start Go backend in new window
Write-Host "[3/4] Starting Go backend..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$backendPath'; Write-Host 'Backend starting...' -ForegroundColor Green; go run main.go"

# STEP 4 — Wait for emulator to boot, then run Flutter
Write-Host "[4/4] Waiting 20s for emulator to boot..." -ForegroundColor Yellow
Write-Host "(You'll see the emulator window open)" -ForegroundColor Gray
Start-Sleep -Seconds 20

Write-Host ""
Write-Host "Launching Flutter app on emulator..." -ForegroundColor Green
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$mobilePath'; flutter run"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " All systems launched!" -ForegroundColor Green
Write-Host " Backend  -> http://localhost:8080" -ForegroundColor White
Write-Host " Emulator -> booting up" -ForegroundColor White
Write-Host " Flutter  -> connecting..." -ForegroundColor White
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
