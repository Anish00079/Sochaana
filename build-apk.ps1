param([string]$ApiBaseUrl = '', [switch]$OnlineEnabled, [switch]$LiveAds, [switch]$NoAds, [string]$FirebaseConfig = '', [switch]$SupabaseLeaderboard)
$ErrorActionPreference = 'Stop'
if ($SupabaseLeaderboard -and $FirebaseConfig) { throw 'Choose one leaderboard provider.' }
if ($SupabaseLeaderboard -and ($OnlineEnabled -or $ApiBaseUrl)) { throw 'Use SupabaseLeaderboard alone for Supabase online play.' }
if ($FirebaseConfig -and ($ApiBaseUrl -or $OnlineEnabled)) { throw 'Use FirebaseConfig alone for Firebase online play.' }
if ($FirebaseConfig) { $FirebaseConfig = & (Join-Path $PSScriptRoot 'firebase/resolve-build-config.ps1') $FirebaseConfig }
if ($LiveAds -and $NoAds) { throw 'Choose either LiveAds or NoAds, not both.' }
if ($OnlineEnabled -and -not $ApiBaseUrl) { throw 'OnlineEnabled requires the HTTPS address of your deployed quiz backend.' }
if ($ApiBaseUrl) {
    $serverUri = $null
    if (-not [Uri]::TryCreate($ApiBaseUrl, [UriKind]::Absolute, [ref]$serverUri) -or $serverUri.Scheme -ne 'https' -or $serverUri.AbsolutePath -ne '/' -or $serverUri.Query -or $serverUri.Fragment -or $serverUri.UserInfo) {
        throw 'ApiBaseUrl must be an HTTPS origin, for example https://your-server.onrender.com'
    }
    $ApiBaseUrl = $serverUri.GetLeftPart([UriPartial]::Authority)
}
if (Test-Path -LiteralPath 'D:\NepalQuizBuild') {
    $env:GRADLE_USER_HOME = 'D:\NepalQuizBuild\gradle'
}
Push-Location (Join-Path $PSScriptRoot 'mobile')
try {
    & flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'Package installation failed' }
    $buildArguments = @('build', 'apk', '--release')
    if ($FirebaseConfig) { $buildArguments += "--dart-define-from-file=$FirebaseConfig" }
    if ($SupabaseLeaderboard) { $buildArguments += '--dart-define=SUPABASE_LEADERBOARD_ENABLED=true' }
    # Test ads are the default, including release previews. Never test live ads.
    if ($LiveAds) { $buildArguments += '--dart-define=ADMOB_LIVE_ADS=true' }
    if ($NoAds) { $buildArguments += '--dart-define=ADS_ENABLED=false' }
    if ($ApiBaseUrl) { $buildArguments += "--dart-define=API_BASE_URL=$ApiBaseUrl" }
    if ($OnlineEnabled) { $buildArguments += '--dart-define=ONLINE_ENABLED=true' }
    # Native SDK warnings can arrive on stderr. Judge the build by its exit code.
    $nativeBuildErrorPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & flutter @buildArguments
        $nativeBuildExitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $nativeBuildErrorPreference
    }
    if ($nativeBuildExitCode -ne 0) { throw 'APK build failed' }
    $outputDirectory = Join-Path $PSScriptRoot 'dist'
    New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null
    $apkFileName = if ($LiveAds) { 'sochaanaa-live-ads.apk' } elseif ($SupabaseLeaderboard) { 'sochaanaa-supabase.apk' } else { 'sochaanaa.apk' }
    $outputApk = Join-Path $outputDirectory $apkFileName
    Copy-Item -LiteralPath 'build/app/outputs/flutter-apk/app-release.apk' -Destination $outputApk -Force
    $hash = (Get-FileHash -LiteralPath $outputApk -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath (Join-Path $outputDirectory ($apkFileName + '.sha256')) -Value "$hash  $apkFileName"
    Write-Output "APK ready: $outputApk"
} finally { Pop-Location }
