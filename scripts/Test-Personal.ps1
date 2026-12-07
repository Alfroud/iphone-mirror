$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$sdk = Join-Path $repo '.cache/dotnet/dotnet.exe'
$runtime = Join-Path $repo 'outputs/Mirror-v1'
if (-not (Test-Path (Join-Path $runtime 'iPhoneMirror.Core.dll'))) { throw 'Run Build-Personal.ps1 first.' }
$priorPath = $env:Path
Push-Location $repo
try {
    $env:Path = $runtime + ';' + $env:Path
    & $sdk build src/App.Runtime.Tests -c Release ('-p:UsbBridgeRoot=' + $runtime + '/tools')
    if ($LASTEXITCODE) { throw 'Runtime test compilation failed.' }
    & $sdk src/App.Runtime.Tests/bin/Release/net10.0-windows10.0.19041.0/win-x64/IPhoneMirror.App.Runtime.Tests.dll --personal-build-policy
    if ($LASTEXITCODE) { throw 'Personal input policy tests failed.' }
    git diff --check
    if ($LASTEXITCODE) { throw 'Whitespace validation failed.' }
}
finally { $env:Path = $priorPath; Pop-Location }
