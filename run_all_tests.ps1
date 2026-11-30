# Chawa Comprehensive Subsystem Test Suite Runner
# Pre-Defense Quality Assurance Pipeline

$ErrorActionPreference = 'Stop'

function Run-Suite {
    param (
        [string]$Name,
        [string[]]$Files
    )
    Write-Host "`n------------------------------------------------------------" -ForegroundColor Cyan
    Write-Host " Running Subsystem: $Name" -ForegroundColor Cyan
    Write-Host "------------------------------------------------------------" -ForegroundColor Cyan
    
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $fileArgs = $Files -join ' '
    
    flutter test $Files
    if ($LASTEXITCODE -ne 0) {
        Write-Host "`n[FAIL] Test suite failed for: $Name" -ForegroundColor Red
        exit 1
    }
    $stopwatch.Stop()
    Write-Host "[PASS] $Name completed in $($stopwatch.Elapsed.TotalSeconds.ToString('F1'))s" -ForegroundColor Green
}

Write-Host "============================================================" -ForegroundColor Magenta
Write-Host "   CHAWA PRESENTATION READINESS - AUTOMATED TEST PIPELINE   " -ForegroundColor Magenta
Write-Host "============================================================" -ForegroundColor Magenta

$globalStopwatch = [System.Diagnostics.Stopwatch]::StartNew()

# 1. Identity & Permissions
Run-Suite "1. Auth & Identity Subsystem" @(
    "test/data/repositories/auth_repository_test.dart"
)

# 2. Product Catalog & Search Tokens
Run-Suite "2. Product Catalog & Search Tokens" @(
    "test/data/repositories/product_repository_test.dart",
    "test/data/models/product_model_test.dart"
)

# 3. Wallets & Financial Ledger
Run-Suite "3. Wallets & Financial Ledger" @(
    "test/data/repositories/wallet_repository_test.dart"
)

# 4. Wishlist & Social Follows
Run-Suite "4. Wishlist & Shop Follows" @(
    "test/data/repositories/wishlist_repository_test.dart"
)

# 5. Role-to-Role Communication & Chat
Run-Suite "5. Role-to-Role Chat & Shop Inquiries" @(
    "test/data/repositories/chat_repository_test.dart"
)

# 6. Rider Logistics & Earnings
Run-Suite "6. Rider Logistics & COD Confirmation" @(
    "test/data/repositories/rider_repository_test.dart",
    "test/data/repositories/order_repository_test.dart",
    "test/data/repositories/storage_and_reporting_test.dart"
)

# 7. Customer Support & Complaints
Run-Suite "7. Complaints & Support Ticket Lifecycle" @(
    "test/data/repositories/complaint_repository_test.dart"
)

# 8. Marketing & Promotions Engine
Run-Suite "8. Promotions & Role Filtering Engine" @(
    "test/data/repositories/promotion_repository_test.dart"
)

# 9. Checkout & Cart Invariants
Run-Suite "9. Checkout & Delivery Fee Calculation Invariants" @(
    "test/features/customer/checkout_calculation_test.dart",
    "test/features/customer/providers/cart_providers_test.dart"
)

# 10. AI Assistant & Conversational Search
Run-Suite "10. Groq AI Search & Multi-Session Persistence" @(
    "test/data/services/ai_search_service_test.dart",
    "test/data/models/ai_chat_message_test.dart"
)

# 11. Security Rules & Finite State Machine
Run-Suite "11. Security Rules & Strict State Transitions" @(
    "test/firestore_rules_test.dart"
)

# 12. Pre-Defense End-to-End Walkthrough
Run-Suite "12. Pre-Defense End-to-End Order Lifecycle" @(
    "test/pre_defense_walkthrough_test.dart"
)

# 13. UI Components, Presets & Routing
Run-Suite "13. UI Categories, Rating Aggregation & Routing" @(
    "test/category_icons_and_reviews_test.dart",
    "test/router_test.dart"
)

# 14. Theme Gradients, Ambient Backgrounds & Screen Resilience
Run-Suite "14. Theme Gradients, Ambient Backgrounds & Screen Resilience" @(
    "test/app/theme/app_gradients_test.dart",
    "test/features/customer/product_details_screen_test.dart",
    "test/features/auth/onboarding_screen_test.dart",
    "test/features/customer/client_features_test.dart"
)

$globalStopwatch.Stop()

Write-Host "`n============================================================" -ForegroundColor Green
Write-Host "  ALL 14 SUBSYSTEMS PASSED WITH 100% SUCCESS!" -ForegroundColor Green
Write-Host "  Total Execution Time: $($globalStopwatch.Elapsed.TotalSeconds.ToString('F1'))s" -ForegroundColor Green
Write-Host "  STATUS: PRESENTATION READY" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green
