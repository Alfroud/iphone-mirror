[CmdletBinding()]
param(
    [ValidateSet('Debug', 'Release')]
    [string]$Configuration = 'Release',
    [switch]$BootstrapOnly,
    [string]$OutputDirectory = 'outputs/Mirror-v1'
)

$ErrorActionPreference = 'Stop'
$repoRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$manifestPath = Join-Path $PSScriptRoot 'personal-build-manifest.json'
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
$cacheRoot = Join-Path $repoRoot '.cache'
$downloadRoot = Join-Path $cacheRoot 'downloads'
$runtimeRoot = Join-Path $cacheRoot ('upstream-runtime/' + $manifest.upstream.directory)
$sdkRoot = Join-Path $cacheRoot 'dotnet'
$dotnet = Join-Path $sdkRoot 'dotnet.exe'
$publishRoot = Join-Path $cacheRoot 'personal-publish'
$outputRoot = [IO.Path]::GetFullPath((Join-Path $repoRoot $OutputDirectory))

function Assert-WithinRepository([string]$Path) {
    $full = [IO.Path]::GetFullPath($Path)
    if (-not $full.StartsWith($repoRoot + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "Build path is outside this checkout: $full"
    }
    $probe = $full
    while (Test-Path -LiteralPath $probe) {
        if ((Get-Item -LiteralPath $probe -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Build paths must not traverse a reparse point: $probe"
        }
        if ($probe -eq $repoRoot) { break }
        $probe = Split-Path -Parent $probe
    }
    return $full
}

function Get-VerifiedArchive([string]$Url, [string]$Name, [string]$Algorithm, [string]$Hash) {
    $archive = Join-Path $downloadRoot $Name
    $valid = (Test-Path -LiteralPath $archive -PathType Leaf) -and
        ((Get-FileHash -LiteralPath $archive -Algorithm $Algorithm).Hash -ieq $Hash)
    if (-not $valid) {
        $partial = $archive + '.download'
        Write-Host "Downloading $Name"
        Invoke-WebRequest -Uri $Url -OutFile $partial
        if ((Get-FileHash -LiteralPath $partial -Algorithm $Algorithm).Hash -ine $Hash) {
            throw "Downloaded archive checksum mismatch: $Name"
        }
        Move-Item -LiteralPath $partial -Destination $archive -Force
    }
    return $archive
}

foreach ($path in @($cacheRoot, $downloadRoot, $runtimeRoot, $sdkRoot, $publishRoot, $outputRoot)) {
    Assert-WithinRepository $path | Out-Null
}
New-Item -ItemType Directory -Force -Path $downloadRoot | Out-Null
$runtimeArchive = Get-VerifiedArchive $manifest.upstream.url $manifest.upstream.archive 'SHA256' $manifest.upstream.sha256
if (-not (Test-Path -LiteralPath (Join-Path $runtimeRoot 'iPhoneMirror.exe') -PathType Leaf)) {
    Expand-Archive -LiteralPath $runtimeArchive -DestinationPath (Split-Path -Parent $runtimeRoot) -Force
}
$sdkArchive = Get-VerifiedArchive $manifest.sdk.url $manifest.sdk.archive 'SHA512' $manifest.sdk.sha512
if (-not (Test-Path -LiteralPath $dotnet -PathType Leaf)) {
    Expand-Archive -LiteralPath $sdkArchive -DestinationPath $sdkRoot -Force
}
$actualSdk = (& $dotnet --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $actualSdk -ne $manifest.sdk.version) {
    throw "Expected portable .NET SDK $($manifest.sdk.version); found $actualSdk"
}

foreach ($file in $manifest.requiredRuntimeFiles) {
    if (-not (Test-Path -LiteralPath (Join-Path $runtimeRoot $file) -PathType Leaf)) {
        throw "Upstream runtime is incomplete: $file"
    }
}
foreach ($directory in $manifest.requiredRuntimeDirectories) {
    if (-not (Test-Path -LiteralPath (Join-Path $runtimeRoot $directory) -PathType Container)) {
        throw "Upstream runtime directory is missing: $directory"
    }
}
. (Join-Path $PSScriptRoot 'UsbTouchBridgeRuntime.ps1')
Assert-UsbTouchBridgeRuntime -Directory (Join-Path $runtimeRoot 'tools') -Label 'Pinned upstream control runtime'
if ($BootstrapOnly) {
    Write-Host "Verified SDK $actualSdk and $($manifest.upstream.tag) runtime are ready."
    return
}

# Keep the full native/driver/device-control payload from the pinned release.
# Only the WPF application is compiled here; this is not a native source build.
$running = @(Get-Process -Name 'iPhoneMirror' -ErrorAction SilentlyContinue | Where-Object {
    try { $_.Path -and $_.Path.StartsWith($outputRoot + '\', [StringComparison]::OrdinalIgnoreCase) }
    catch { $false }
})
if ($running.Count) { throw 'Close the personal app before rebuilding its output directory.' }

$savedEnvironment = @{}
$buildEnvironment = @{
    DOTNET_ROOT = $sdkRoot
    DOTNET_ROOT_X64 = $sdkRoot
    DOTNET_CLI_TELEMETRY_OPTOUT = '1'
    DOTNET_SKIP_FIRST_TIME_EXPERIENCE = '1'
    NUGET_PACKAGES = (Join-Path $cacheRoot 'nuget')
}
foreach ($entry in $buildEnvironment.GetEnumerator()) {
    $savedEnvironment[$entry.Key] = [Environment]::GetEnvironmentVariable($entry.Key, 'Process')
    [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'Process')
}
Push-Location $repoRoot
try {
    $project = Join-Path $repoRoot 'src/App/iPhoneMirror.App.csproj'
    $bridgeProperty = '-p:UsbBridgeRoot=' + (Join-Path $runtimeRoot 'tools')
    & $dotnet restore $project $bridgeProperty -p:NuGetAudit=false
    if ($LASTEXITCODE) { throw "Application restore failed ($LASTEXITCODE)." }
    & $dotnet publish $project --no-restore --configuration $Configuration --runtime win-x64 `
        --self-contained true --output $publishRoot $bridgeProperty -p:NuGetAudit=false
    if ($LASTEXITCODE) { throw "Application publish failed ($LASTEXITCODE)." }

    New-Item -ItemType Directory -Force -Path $outputRoot | Out-Null
    Get-ChildItem -LiteralPath $runtimeRoot -Force | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $outputRoot -Recurse -Force
    }
    Get-ChildItem -LiteralPath $publishRoot -Force | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $outputRoot -Recurse -Force
    }
    Assert-UsbTouchBridgeRuntime -Directory (Join-Path $outputRoot 'tools') -Label 'Personal app control runtime'
    $sourceCommit = (& git rev-parse HEAD | Out-String).Trim()
    $receipt = [ordered]@{
        schema = 1
        builtAtUtc = [DateTime]::UtcNow.ToString('o')
        sourceCommit = $sourceCommit
        sourceIncludesWorkingTreeChanges = [bool](& git status --porcelain --untracked-files=no)
        sdk = $actualSdk
        configuration = $Configuration
        upstreamRuntimeTag = $manifest.upstream.tag
        upstreamRuntimeSha256 = $manifest.upstream.sha256
        buildType = 'WPF source build with unmodified prebuilt upstream native and control runtime'
        applicationSha256 = (Get-FileHash -LiteralPath (Join-Path $outputRoot 'iPhoneMirror.exe') -Algorithm SHA256).Hash.ToLowerInvariant()
    }
    $receipt | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $outputRoot 'personal-build.json') -Encoding utf8
    Copy-Item -LiteralPath $manifestPath -Destination (Join-Path $outputRoot 'personal-build-manifest.json') -Force
    Write-Host "Personal app ready: $(Join-Path $outputRoot 'iPhoneMirror.exe')"
}
finally {
    Pop-Location
    foreach ($entry in $savedEnvironment.GetEnumerator()) {
        [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'Process')
    }
}
