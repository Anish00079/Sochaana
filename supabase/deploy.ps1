param([string]$ProjectRef = 'zenlhiukpvgvxfqcakok')
$ErrorActionPreference = 'Stop'
if ($ProjectRef -notmatch '^[a-z]{20}$') { throw 'Invalid Supabase project reference.' }
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    $env:NODE_OPTIONS = '--preserve-symlinks --preserve-symlinks-main'
    # Native CLIs print progress on stderr; their exit codes determine failure.
    $ErrorActionPreference = 'Continue'
    & npm.cmd run supabase:prepare
    if ($LASTEXITCODE -ne 0) { throw 'Catalog preparation failed.' }
    & npm.cmd run test:supabase-leaderboard
    if ($LASTEXITCODE -ne 0) { throw 'Leaderboard security tests failed.' }
    & npm.cmd run test:supabase-rooms
    if ($LASTEXITCODE -ne 0) { throw 'Room security tests failed.' }
    & npm.cmd run supabase -- db query --linked --project-ref $ProjectRef --file supabase/setup.generated.sql
    if ($LASTEXITCODE -ne 0) { throw 'Supabase database deployment failed.' }
    & npm.cmd run supabase -- config diff --project-ref $ProjectRef
    if ($LASTEXITCODE -ne 0) { throw 'Supabase auth configuration check failed.' }
    & npm.cmd run supabase -- config push --project-ref $ProjectRef --yes
    if ($LASTEXITCODE -ne 0) { throw 'Supabase anonymous authentication setup failed.' }
    Write-Output "Supabase leaderboard deployed to $ProjectRef. Verify live sign-in and a complete quiz before release."
} finally { Pop-Location }
