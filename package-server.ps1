# Build a server-only upload bundle. Local databases, secrets and tools are never included.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$projectRoot = $PSScriptRoot
$outputDirectory = Join-Path $projectRoot 'dist'
New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null
$outputPath = Join-Path $outputDirectory 'nepal-quest-server.zip'
$files = @('package.json', 'package-lock.json', 'render.yaml', '.gitignore', '.env.example',
    'backend/schema.sql', 'backend/scripts/backup.js', 'backend/scripts/setup.js', 'deploy/RENDER.md')
foreach ($directory in @('backend/src', 'backend/migrations', 'backend/content', 'backend/media')) {
    $files += Get-ChildItem -LiteralPath (Join-Path $projectRoot $directory) -File -Recurse | ForEach-Object {
        $_.FullName.Substring($projectRoot.Length + 1).Replace('\', '/')
    }
}
foreach ($relativePath in $files) {
    if (-not (Test-Path -LiteralPath (Join-Path $projectRoot $relativePath) -PathType Leaf)) {
        throw "Required deployment file missing: $relativePath"
    }
}
$stream = [System.IO.File]::Open($outputPath, [System.IO.FileMode]::Create)
try {
    $archive = [System.IO.Compression.ZipArchive]::new($stream, [System.IO.Compression.ZipArchiveMode]::Create, $true)
    try {
        foreach ($relativePath in $files) {
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,
                (Join-Path $projectRoot $relativePath), $relativePath,
                [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
        }
    } finally { $archive.Dispose() }
} finally { $stream.Dispose() }
Write-Output "Server package ready: $outputPath"
Write-Output 'Extract into a new GitHub/GitLab repository, then connect that repository as a Render Blueprint.'
Write-Output 'See deploy/RENDER.md. Hosting requires your account; creating this ZIP does not deploy anything.'
