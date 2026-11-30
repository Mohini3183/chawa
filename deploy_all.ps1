# Chawa Production Deployment Script
# Steps: Clean -> Pub Get -> Analyze -> Test -> Build Web -> Build APK -> Deploy Firestore -> Deploy Hosting

$ErrorActionPreference = 'Stop'

function Execute-Step {
    param (
        [string]$Title,
        [scriptblock]$Action
    )
    Write-Host "`n======================================" -ForegroundColor Cyan
    Write-Host "$Title" -ForegroundColor Cyan
    Write-Host "======================================" -ForegroundColor Cyan
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        & $Action
        $stopwatch.Stop()
        Write-Host "-> Completed in $($stopwatch.Elapsed.TotalSeconds.ToString('F1'))s" -ForegroundColor Green
    }
    catch {
        $stopwatch.Stop()
        Write-Host "`n[ERROR] Step failed: $_" -ForegroundColor Red
        exit 1
    }
}

# 1. Clean & Dependencies
Execute-Step "1. Running flutter clean & pub get..." {
    flutter clean
    if ($LASTEXITCODE -ne 0) { throw "flutter clean failed with code $LASTEXITCODE" }
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed with code $LASTEXITCODE" }
}

# 2. Static Analysis
Execute-Step "2. Running flutter analyze..." {
    flutter analyze
    if ($LASTEXITCODE -ne 0) { throw "flutter analyze found issues" }
}

# 3. Unit & Integration Tests
Execute-Step "3. Running all subsystem test suites..." {
    powershell -ExecutionPolicy Bypass -File .\run_all_tests.ps1
    if ($LASTEXITCODE -ne 0) { throw "Subsystem test suites failed" }
}

# Load optional build-time keys from local .env (never committed to Git)
$dartDefines = @()
if (Test-Path ".env") {
    Get-Content ".env" | ForEach-Object {
        if ($_ -match "^GROQ_API_KEY=(.+)$") {
            $dartDefines += "--dart-define=CHAWA_GROQ_API_KEY=$($Matches[1].Trim())"
        }
        if ($_ -match "^SUPABASE_ANON_KEY=(.+)$") {
            $dartDefines += "--dart-define=CHAWA_SUPABASE_ANON_KEY=$($Matches[1].Trim())"
        }
        if ($_ -match "^SUPABASE_URL=(.+)$") {
            $dartDefines += "--dart-define=CHAWA_SUPABASE_URL=$($Matches[1].Trim())"
        }
    }
}

# 4. Build Web App
Execute-Step "4. Building Web App (Release)..." {
    flutter build web --release @dartDefines
    if ($LASTEXITCODE -ne 0) { throw "flutter build web failed with code $LASTEXITCODE" }
}

# 5. Build Android APK
Execute-Step "5. Building Android APK (Release)..." {
    flutter build apk --release @dartDefines
    if ($LASTEXITCODE -ne 0) { throw "flutter build apk failed with code $LASTEXITCODE" }
}

# 6. Deploy Firestore Rules & Indexes
Execute-Step "6. Deploying Firestore Rules & Indexes..." {
    firebase deploy --project chawa-1 --only firestore:rules,firestore:indexes
    if ($LASTEXITCODE -ne 0) { throw "firebase deploy firestore failed with code $LASTEXITCODE" }
}

# 7. Deploy to Firebase Hosting
Execute-Step "7. Deploying to Firebase Hosting..." {
    firebase deploy --project chawa-1 --only hosting
    if ($LASTEXITCODE -ne 0) { throw "firebase deploy hosting failed with code $LASTEXITCODE" }
}

Write-Host "`n======================================" -ForegroundColor Green
Write-Host "🎉 ALL DEPLOYMENT STEPS COMPLETED SUCCESSFULLY!" -ForegroundColor Green
Write-Host "======================================" -ForegroundColor Green
