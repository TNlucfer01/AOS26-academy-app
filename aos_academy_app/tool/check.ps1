# AOS26: local mirror of .github/workflows/AOS26-app-checks.yml for Windows PowerShell.
# Usage (from aos_academy_app/):
#   .\tool\check.ps1            # guardrails + flutter analyze + flutter test
#   .\tool\check.ps1 -SkipTests # fast iteration: guardrails + flutter analyze
param(
  [switch]$SkipTests
)

$ErrorActionPreference = 'Stop'

function Assert-NoMatch {
  param(
    [string[]]$Paths,
    [string]$Pattern,
    [string]$Message,
    [string[]]$Exclude = @()
  )
  $files = foreach ($p in $Paths) {
    if (Test-Path $p) {
      Get-ChildItem -Recurse -File -Path $p -Filter '*.dart' | Where-Object { $Exclude -notcontains $_.Name }
    }
  }
  if (-not $files) { return }
  $hits = Select-String -Path $files.FullName -Pattern $Pattern
  if ($hits) {
    $hits | ForEach-Object { Write-Host "$($_.Path):$($_.LineNumber): $($_.Line.Trim())" -ForegroundColor Red }
    throw $Message
  }
}

Write-Host 'Running architecture guardrails...'
$widgetFiles = Get-ChildItem -Recurse -File -Path 'lib/ui' -Filter '*.dart' |
  Where-Object { $_.FullName -match '[\\/](core[\\/]ui|widgets)[\\/]' }
if ($widgetFiles) {
  $hits = Select-String -Path $widgetFiles.FullName -Pattern 'api_exception\.dart'
  if ($hits) {
    $hits | ForEach-Object { Write-Host "$($_.Path):$($_.LineNumber): $($_.Line.Trim())" -ForegroundColor Red }
    throw 'Widget files must not import api_exception.dart.'
  }
  $repoHits = $widgetFiles |
    Where-Object { $_.Name -notin @('auth_gate.dart', 'after_login_check.dart') } |
    ForEach-Object { Select-String -Path $_.FullName -Pattern 'data/repositories/' }
  if ($repoHits) {
    $repoHits | ForEach-Object { Write-Host "$($_.Path):$($_.LineNumber): $($_.Line.Trim())" -ForegroundColor Red }
    throw 'Widget files must not import data/repositories/.'
  }
}

Assert-NoMatch -Paths @('lib/ui') -Pattern 'Something went wrong\. Please try again\.' `
  -Message 'Use defaultErrorMessage from lib/utils/command.dart or cmd.errorMessage.'
Assert-NoMatch -Paths @('lib/ui') -Pattern 'showDatePicker\(' -Exclude @('ist_date_time_picker.dart') `
  -Message 'Use pickIstDateTime from lib/ui/core/ui/ist_date_time_picker.dart.'
Assert-NoMatch -Paths @('lib/domain', 'lib/data') -Pattern "import '([^']*/)?ui/|import 'package:aos_academy_app/ui/" `
  -Message 'lib/domain and lib/data must not import from lib/ui.'
Assert-NoMatch -Paths @('lib/ui') -Pattern "(==|!=)\s*['""](draft|sent|closed)['""]" `
  -Message 'Use AssessmentStatus or model getters instead of raw status literals in lib/ui.'
# Only calls and WhatsApp leave the app (AD-41). These files open nothing else.
Assert-NoMatch -Paths @('lib') -Pattern 'launchUrl\(|links\??\.open\(|openLink\(' -Exclude @(
  'external_link_service.dart', 'auth_repository.dart', 'login_viewmodel.dart',
  'profile_viewmodel.dart', 'competition_viewmodel.dart', 'student_page_viewmodel.dart'
) -Message 'Keep it in the app: save files with FileSaveService, pay through PaymentsRepository (AD-41).'
if (Select-String -Path 'lib/data/services/api/api_client.dart' -Pattern '\b(tokenProvider|onSessionEnded)\b') {
  throw 'Pass ApiSession into ApiClient instead of adding tokenProvider/onSessionEnded fields.'
}
if (-not (Select-String -Path 'android/app/src/main/AndroidManifest.xml' -Pattern 'android\.permission\.INTERNET')) {
  throw 'android/app/src/main/AndroidManifest.xml must declare android.permission.INTERNET for release APKs.'
}

Write-Host 'Running flutter analyze...'
flutter analyze
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if (-not $SkipTests) {
  Write-Host 'Running flutter test...'
  flutter test
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

Write-Host 'All checks passed.' -ForegroundColor Green
