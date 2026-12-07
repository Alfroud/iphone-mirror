[CmdletBinding()]
param([string]$Version = '1.0.0')
$ErrorActionPreference = 'Stop'
$repo = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$inputRoot = Join-Path $repo 'outputs/Mirror-v1-release'
$stage = Join-Path $repo ('outputs/package-' + $Version + '-' + [Guid]::NewGuid().ToString('N'))
$release = Join-Path $repo 'release'
New-Item -ItemType Directory -Force -Path $stage,$release | Out-Null
if (-not (Test-Path (Join-Path $inputRoot 'iPhoneMirror.exe'))) { throw 'Build outputs/Mirror-v1-release first.' }
foreach ($file in Get-ChildItem -LiteralPath $inputRoot -File -Recurse) {
    $relative = [IO.Path]::GetRelativePath($inputRoot, $file.FullName)
    # Download device support on first setup instead of redistributing Apple DDIs.
    # Do not include the upstream SBOM as if it described the modified frontend.
    if ($relative -match '^(tools[\\/]ddi|_manifest)[\\/]' -or
        $file.Extension -in '.log','.dmp','.pcap','.pcapng','.pfx','.p12','.key') { continue }
    $target = Join-Path $stage $relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
    Copy-Item -LiteralPath $file.FullName -Destination $target
}
Copy-Item (Join-Path $repo 'README.md') (Join-Path $stage 'README.md')
Copy-Item (Join-Path $repo 'README.upstream.md') (Join-Path $stage 'README.upstream.md')
Copy-Item (Join-Path $repo 'src/App/Assets/Fonts/OFL.txt') (Join-Path $stage 'licenses/Inter-OFL.txt')
$commit = (& git -C $repo rev-parse HEAD).Trim()
$receipt = [ordered]@{ version=$Version; sourceCommit=$commit; upstreamRuntime='v1.8.5-pre7'; developerImagesIncluded=$false; applicationSha256=(Get-FileHash (Join-Path $stage 'iPhoneMirror.exe') -Algorithm SHA256).Hash.ToLowerInvariant() }
$receipt | ConvertTo-Json | Set-Content (Join-Path $stage 'release-provenance.json') -Encoding utf8
$zip = Join-Path $release "Mirror-v$Version-win-x64.zip"
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -CompressionLevel Optimal -Force
$source = Join-Path $release 'upstream-source-v1.8.5-pre7.zip'
if (-not (Test-Path $source)) {
    Invoke-WebRequest 'https://codeload.github.com/RayrenSX/iPhoneMirror/zip/e30708ed0e66f8103967bfac7a38c143c58e6c67' -OutFile $source
}
@($zip,$source) | ForEach-Object {
    (Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash.ToLowerInvariant() + '  ' + [IO.Path]::GetFileName($_)
} | Set-Content (Join-Path $release 'SHA256SUMS.txt') -Encoding ascii
Write-Host "Release files ready in $release"
