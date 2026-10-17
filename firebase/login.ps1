$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$env:NODE_OPTIONS = '--preserve-symlinks --preserve-symlinks-main'
$authHelper = Join-Path $PSScriptRoot 'auth-session.cjs'
Write-Host 'Preparing Google sign-in for Firebase...'
$loginOutput = & node $authHelper start
if ($LASTEXITCODE -ne 0) { throw 'Could not start Firebase sign-in.' }
$session = $loginOutput | ConvertFrom-Json
if ($session.signedIn) { Write-Host 'Firebase is already signed in.' -ForegroundColor Green; return }
$loginUrl = $session.loginUrl
if (-not $loginUrl) { throw 'Firebase did not return a sign-in link.' }
Write-Host 'Your browser will open the official Firebase sign-in page.'
Write-Host ('Session ID: ' + $session.sessionId)
Start-Process -FilePath $loginUrl
Write-Host 'Choose your Google account and approve access. Copy the authorization code shown by Firebase.'
Write-Host 'Paste it into this terminal only, not into the chat. Input is hidden.'
$secureCode = Read-Host 'Firebase authorization code' -AsSecureString
$codePointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureCode)
try {
    $authorizationCode = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($codePointer)
    $completion = ($authorizationCode | & node $authHelper finish | Out-String)
    if ($LASTEXITCODE -ne 0) { throw 'Firebase sign-in failed. Run this helper again to retry.' }
    $marker = Join-Path (Get-Location) 'tmp/firebase-login-complete.txt'
    [IO.File]::WriteAllText($marker, (Get-Date).ToString('o'))
    Write-Host 'Firebase sign-in completed. You can return to the chat.' -ForegroundColor Green
} finally {
    $authorizationCode = $null
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($codePointer)
    $secureCode.Dispose()
}
