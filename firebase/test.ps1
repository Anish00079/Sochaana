param([switch]$Interactive)
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
$previousNodeOptions = $env:NODE_OPTIONS
$testWorkspace = Join-Path ([IO.Path]::GetTempPath()) ('sochaanaa-firebase-' + [Guid]::NewGuid().ToString('N'))
try {
    $env:NODE_OPTIONS = '--preserve-symlinks --preserve-symlinks-main'
    & node firebase/prepare.mjs
    if ($LASTEXITCODE -ne 0) { throw 'Question catalog failed validation.' }
    # Firebase's file watcher resolves parent paths even with Node's symlink
    # flags. Stage the functions outside OneDrive for emulator-only execution.
    $testFunctions = Join-Path $testWorkspace 'functions'
    New-Item -ItemType Directory -Path $testFunctions -Force | Out-Null
    foreach ($file in @('index.js', 'service.js', 'domain.js', 'catalog.json', 'package.json', 'package-lock.json', 'functions.yaml')) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot "functions/$file") -Destination $testFunctions
    }
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'firestore.rules') -Destination $testWorkspace
    $config = @{
        functions = @(@{source='functions'; codebase='quiz-leaderboard'; runtime='nodejs22'})
        firestore = @{rules='firestore.rules'}
        emulators = @{auth=@{port=9099}; functions=@{port=5001}; firestore=@{port=8080}; ui=@{enabled=$false}; singleProjectMode=$true}
    } | ConvertTo-Json -Depth 8
    [IO.File]::WriteAllText((Join-Path $testWorkspace 'firebase.json'), $config)
    [IO.File]::WriteAllText((Join-Path $testFunctions '.env.local'), 'ENFORCE_APP_CHECK=false')
    & npm.cmd ci --prefix $testFunctions --no-audit --no-fund
    if ($LASTEXITCODE -ne 0) { throw 'Emulator dependency staging failed.' }
    $cli = Join-Path (Get-Location) 'node_modules/firebase-tools/lib/bin/firebase.js'
    $testFile = Join-Path $PSScriptRoot 'test/leaderboard.test.mjs'
    $testFileJson = ConvertTo-Json -InputObject $testFile -Compress
    $runner = "import { spawnSync } from 'node:child_process'; const result = spawnSync(process.execPath, ['--test', $testFileJson], {stdio: 'inherit'}); process.exit(result.status ?? 1);"
    [IO.File]::WriteAllText((Join-Path $testWorkspace 'run-tests.mjs'), $runner)
    Push-Location $testWorkspace
    try {
        if ($Interactive) {
            & node $cli emulators:start --project demo-sochaanaa --only firestore,auth,functions
        } else {
            & node $cli emulators:exec --project demo-sochaanaa --only firestore,auth,functions 'node run-tests.mjs'
        }
        $testExitCode = $LASTEXITCODE
    } finally { Pop-Location }
    if ($testExitCode -ne 0) { throw "Firebase emulator tests failed. Logs: $testWorkspace" }
    if (-not $Interactive) { Write-Output "Firebase emulator tests passed. Logs: $testWorkspace" }
} finally {
    $env:NODE_OPTIONS = $previousNodeOptions
    Pop-Location
}
