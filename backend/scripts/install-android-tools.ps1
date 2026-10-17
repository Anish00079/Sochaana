$ErrorActionPreference = 'Stop'
$downloadDirectory = Join-Path $PSScriptRoot '../../.tools/downloads'
$toolDirectory = Join-Path $env:LOCALAPPDATA 'NepalQuiz'
$sdkDirectory = if (Test-Path -LiteralPath 'D:\NepalQuizBuild') { 'D:\NepalQuizBuild\AndroidSdk' } else { Join-Path $env:LOCALAPPDATA 'Android/Sdk' }
New-Item -ItemType Directory -Force -Path $downloadDirectory, $toolDirectory, $sdkDirectory | Out-Null
$jdk = Get-ChildItem -LiteralPath $toolDirectory -Directory -Filter 'jdk-*' | Select-Object -First 1
if (-not $jdk) {
    $release = Invoke-RestMethod 'https://api.adoptium.net/v3/assets/latest/21/hotspot?architecture=x64&image_type=jdk&os=windows&vendor=eclipse'
    $package = $release[0].binary.package
    $jdkZip = Join-Path $downloadDirectory 'jdk.zip'
    & curl.exe --fail --location --retry 3 --output $jdkZip $package.link
    if ($LASTEXITCODE -ne 0) { throw 'JDK download failed' }
    if ((Get-FileHash -LiteralPath $jdkZip -Algorithm SHA256).Hash.ToLowerInvariant() -ne $package.checksum) { throw 'JDK checksum mismatch' }
    Expand-Archive -LiteralPath $jdkZip -DestinationPath $toolDirectory -Force
    $jdk = Get-ChildItem -LiteralPath $toolDirectory -Directory -Filter 'jdk-*' | Select-Object -First 1
}
$manager = Join-Path $sdkDirectory 'cmdline-tools/latest/bin/sdkmanager.bat'
if (-not (Test-Path -LiteralPath $manager)) {
    $sdkZip = Join-Path $downloadDirectory 'android-commandline.zip'
    & curl.exe --fail --location --retry 3 --output $sdkZip 'https://dl.google.com/android/repository/commandlinetools-win-15859902_latest.zip'
    if ($LASTEXITCODE -ne 0) { throw 'Android tools download failed' }
    if ((Get-FileHash -LiteralPath $sdkZip -Algorithm SHA256).Hash.ToLowerInvariant() -ne '90ae805d20434428bffcb699c290860f19bb5f66a67e6b330067e3de801fb04a') { throw 'Android tools checksum mismatch' }
    $stageDirectory = Join-Path $downloadDirectory 'android-unpacked'
    Expand-Archive -LiteralPath $sdkZip -DestinationPath $stageDirectory -Force
    $latestDirectory = Join-Path $sdkDirectory 'cmdline-tools/latest'
    New-Item -ItemType Directory -Force -Path $latestDirectory | Out-Null
    Copy-Item -Path (Join-Path $stageDirectory 'cmdline-tools/*') -Destination $latestDirectory -Recurse -Force
}
$env:JAVA_HOME = $jdk.FullName
$env:ANDROID_HOME = $sdkDirectory
& flutter config --jdk-dir $jdk.FullName --android-sdk $sdkDirectory
if ($LASTEXITCODE -ne 0) { throw 'Flutter configuration failed' }
1..100 | ForEach-Object { 'y' } | & $manager "--sdk_root=$sdkDirectory" --licenses
& $manager "--sdk_root=$sdkDirectory" 'platform-tools' 'platforms;android-36' 'build-tools;36.0.0' 'ndk;28.2.13676358'
if ($LASTEXITCODE -ne 0) { throw 'Android SDK package installation failed' }
Write-Output "Android SDK ready at $sdkDirectory"
