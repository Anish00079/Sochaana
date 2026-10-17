param([string]$FirebaseConfig = '', [switch]$SupabaseLeaderboard)
$ErrorActionPreference = 'Stop'
if ($SupabaseLeaderboard -and $FirebaseConfig) { throw 'Choose one leaderboard provider.' }
if ($FirebaseConfig) { $FirebaseConfig = & (Join-Path $PSScriptRoot 'firebase/resolve-build-config.ps1') $FirebaseConfig }
$bundleSigningProperties = Join-Path $PSScriptRoot 'mobile/android/key.properties'
if (-not (Test-Path -LiteralPath $bundleSigningProperties)) {
    throw 'Google Play bundles require the private upload signing configuration in mobile/android/key.properties.'
}
if (Test-Path -LiteralPath 'D:\NepalQuizBuild') {
    $env:GRADLE_USER_HOME = 'D:\NepalQuizBuild\gradle'
}
Push-Location (Join-Path $PSScriptRoot 'mobile')
try {
    & flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'Package installation failed' }
    $bundleBuildErrorPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $bundleArguments = @('build', 'appbundle', '--release', '--dart-define=ADMOB_LIVE_ADS=true')
        if ($FirebaseConfig) { $bundleArguments += "--dart-define-from-file=$FirebaseConfig" }
    if ($SupabaseLeaderboard) { $bundleArguments += '--dart-define=SUPABASE_LEADERBOARD_ENABLED=true' }
        & flutter @bundleArguments
        $bundleBuildExitCode = $LASTEXITCODE
    } finally { $ErrorActionPreference = $bundleBuildErrorPreference }
    if ($bundleBuildExitCode -ne 0) { throw 'App bundle build failed' }
    $bundleOutputDirectory = Join-Path $PSScriptRoot 'dist'
    New-Item -ItemType Directory -Force -Path $bundleOutputDirectory | Out-Null
    $bundleOutputFile = Join-Path $bundleOutputDirectory 'sochaanaa-play-store.aab'
    Copy-Item -LiteralPath 'build/app/outputs/bundle/release/app-release.aab' -Destination $bundleOutputFile -Force
    $bundleHash = (Get-FileHash -LiteralPath $bundleOutputFile -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath ($bundleOutputFile + '.sha256') -Value "$bundleHash  sochaanaa-play-store.aab"
    Write-Output "Google Play bundle ready: $bundleOutputFile"
} finally { Pop-Location }
