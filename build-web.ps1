param([string]$ApiBaseUrl = '', [switch]$OnlineEnabled, [string]$FirebaseConfig = '', [switch]$SupabaseLeaderboard)
$ErrorActionPreference = 'Stop'
if ($SupabaseLeaderboard -and $FirebaseConfig) { throw 'Choose one leaderboard provider.' }
if ($SupabaseLeaderboard -and ($OnlineEnabled -or $ApiBaseUrl)) { throw 'Use SupabaseLeaderboard alone for Supabase online play.' }
if ($FirebaseConfig -and ($ApiBaseUrl -or $OnlineEnabled)) { throw 'Use FirebaseConfig alone for Firebase online play.' }
if ($FirebaseConfig) { $FirebaseConfig = & (Join-Path $PSScriptRoot 'firebase/resolve-build-config.ps1') $FirebaseConfig }
if ($OnlineEnabled -and -not $ApiBaseUrl) {
    throw 'OnlineEnabled requires the HTTPS address of your deployed quiz backend.'
}
if ($ApiBaseUrl) {
$serverUri = $null
if (-not [Uri]::TryCreate($ApiBaseUrl, [UriKind]::Absolute, [ref]$serverUri) -or $serverUri.Scheme -ne 'https' -or $serverUri.AbsolutePath -ne '/' -or $serverUri.Query -or $serverUri.Fragment -or $serverUri.UserInfo) {
    throw 'ApiBaseUrl must be an HTTPS origin, for example https://your-server.onrender.com'
}
$ApiBaseUrl = $serverUri.GetLeftPart([UriPartial]::Authority)
}
Push-Location (Join-Path $PSScriptRoot 'mobile')
try {
    $buildArguments = @('build', 'web', '--release', '--no-web-resources-cdn')
    if ($FirebaseConfig) { $buildArguments += "--dart-define-from-file=$FirebaseConfig" }
    if ($SupabaseLeaderboard) { $buildArguments += '--dart-define=SUPABASE_LEADERBOARD_ENABLED=true' }
    if ($ApiBaseUrl) { $buildArguments += "--dart-define=API_BASE_URL=$ApiBaseUrl" }
    if ($OnlineEnabled) { $buildArguments += '--dart-define=ONLINE_ENABLED=true' }
    & flutter @buildArguments
    if ($LASTEXITCODE -ne 0) { throw 'Web build failed' }
    Write-Output 'Web app ready in mobile/build/web. Publish this directory on your HTTPS static host.'
} finally { Pop-Location }
