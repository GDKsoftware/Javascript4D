param(
    [string]$Delphi = $(if ($env:BDS) { $env:BDS } else { 'C:\Program Files (x86)\Embarcadero\Studio\37.0' }),
    [string]$Sdk = '',
    [string[]]$TestArguments = @()
)

# Builds the test suite with the Linux64 compiler and the Ubuntu SDK that RAD Studio installed
# (Documents\Embarcadero\Studio\SDKs\ubuntu*.sdk) and runs it under WSL.

$ErrorActionPreference = 'Stop'

$Root = $PSScriptRoot
$Output = Join-Path $Root 'Linux64\Debug'
$Compiler = Join-Path $Delphi 'bin\dcclinux64.exe'
$Library = Join-Path $Delphi 'lib\linux64\release'
$DUnitX = Join-Path $Delphi 'source\DUnitX'

if (-not $Sdk) {
    $SdkRoot = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Embarcadero\Studio\SDKs'
    $Sdk = @(Get-ChildItem $SdkRoot -Directory -Filter 'ubuntu*.sdk' | Sort-Object Name)[-1].FullName
}
$Gcc = @(Get-ChildItem (Join-Path $Sdk 'usr\lib\gcc\x86_64-linux-gnu') -Directory | Sort-Object Name)[-1].FullName
$LinkerPath = @($Gcc, (Join-Path $Sdk 'usr\lib\x86_64-linux-gnu'), (Join-Path $Sdk 'lib\x86_64-linux-gnu'),
    (Join-Path $Sdk 'lib64'), $Library) -join ';'

$Sources = 'Core', 'Lexer', 'Parser', 'Runtime', 'API' | ForEach-Object { Join-Path $Root "..\Source\$_" }
$SearchPath = (@($Library) + $Sources + @($DUnitX)) -join ';'

New-Item -ItemType Directory -Force -Path $Output | Out-Null
Push-Location $Root
try {
    & $Compiler --no-config -B -Q '-$O-' '-$W+' '-$R+' '-$Q+' '-DDEBUG;CI' '-NSSystem;Xml;Data;Datasnap;Web;Soap' `
        "-U$SearchPath" "-I$SearchPath" "-E$Output" "-N0$Output" "--syslibroot:$Sdk" "--libpath:$LinkerPath" `
        'JS4D.Tests.dpr'
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
}
finally {
    Pop-Location
}

& wsl --cd $Output -e ./JS4D.Tests @TestArguments
exit $LASTEXITCODE
