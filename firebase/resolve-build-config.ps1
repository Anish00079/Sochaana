param([Parameter(Mandatory=$true)][string]$ConfigPath)
$ErrorActionPreference = 'Stop'
$resolved = (Resolve-Path -LiteralPath $ConfigPath).Path
$config = Get-Content -LiteralPath $resolved -Raw | ConvertFrom-Json
foreach ($name in @('FIREBASE_PROJECT_ID', 'FIREBASE_API_KEY', 'FIREBASE_APP_ID', 'FIREBASE_MESSAGING_SENDER_ID')) {
    if (-not $config.$name -or $config.$name -like 'YOUR_*') { throw "Missing Firebase setting: $name" }
}
if ($config.FIREBASE_ENABLED -ne $true) { throw 'FIREBASE_ENABLED must be true.' }
if ($config.FIREBASE_EMULATOR_HOST) { throw 'Release builds cannot use Firebase emulators.' }
Write-Output $resolved
