[CmdletBinding()]
param(
    [string] $PerlVersion,
    [Parameter(Mandatory)] [string] $BuildRoot,
    [ValidateRange(1, 64)] [int] $Jobs = 2
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$profilePath = Join-Path $PSScriptRoot 'windows-x64.json'
$profile = Get-Content -LiteralPath $profilePath -Raw | ConvertFrom-Json -AsHashtable
if (!$PerlVersion) {
    $PerlVersion = $profile.defaultPerl
}
if ($PerlVersion -notmatch '^5\.[0-9]+\.[0-9]+$' -or !$profile.perl.Contains($PerlVersion)) {
    throw "Unknown Perl version $PerlVersion. Configured versions are $($profile.perl.Keys -join ', ')."
}
if ($env:OS -ne 'Windows_NT' -or ![Environment]::Is64BitProcess) {
    throw 'A Windows x64 PowerShell 7 process is required.'
}

$perlSource = $profile.perl[$PerlVersion]
$BuildRoot = [IO.Path]::GetFullPath($BuildRoot)
if ($BuildRoot -notmatch '^[a-zA-Z]:\\[a-zA-Z0-9_\\.-]+$') {
    throw 'Use a local Windows build path with no spaces or shell metacharacters.'
}
$build = Join-Path $BuildRoot "perl-$PerlVersion-msw-x64-$($profile.citrusRelease)"
if (Test-Path -LiteralPath $build) {
    throw "Build directory already exists: $build. Use a fresh build root."
}

function Invoke-Checked([string] $Program, [string[]] $Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Program failed with exit code $LASTEXITCODE while running $($Arguments -join ' ')."
    }
}

function Get-VerifiedFile($InputSpec) {
    $url = [uri] $InputSpec.url
    if ($url.Scheme -ne 'https' -or $InputSpec.sha256 -notmatch '^[a-f0-9]{64}$') {
        throw "Invalid URL or SHA-256 in the profile: $url"
    }
    $path = Join-Path $downloads ([IO.Path]::GetFileName($url.AbsolutePath))
    Invoke-Checked curl.exe @('--fail', '--location', '--silent', '--show-error', '--retry', '3', '--output', $path, $url.AbsoluteUri)
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ine $InputSpec.sha256) {
        throw "SHA-256 mismatch for $url."
    }
    return $path
}

$downloads = Join-Path $build 'downloads'
$source = Join-Path $build "perl-$PerlVersion"
$toolRoot = Join-Path $build 'toolchain'
$install = Join-Path $build 'perl'
$logs = Join-Path $build 'logs'
$null = New-Item -ItemType Directory -Path $downloads, $toolRoot, $logs
Start-Transcript -LiteralPath (Join-Path $logs 'build.txt')
$oldPath = $env:Path
$environmentNames = 'PERL5LIB', 'PERLLIB', 'PERL5OPT', 'PERL_LOCAL_LIB_ROOT', 'PERL_MB_OPT', 'PERL_MM_OPT', 'MAKEFLAGS'
$oldEnvironment = @{}
try {
    foreach ($name in $environmentNames) {
        $oldEnvironment[$name] = [Environment]::GetEnvironmentVariable($name)
        [Environment]::SetEnvironmentVariable($name, $null)
    }
    Copy-Item -LiteralPath $profilePath -Destination $logs
    $sourceArchive = Get-VerifiedFile $perlSource
    Invoke-Checked tar.exe @('-xzf', $sourceArchive, '-C', $build)
    foreach ($set in $perlSource.patchSets) {
        if (!$profile.patchSets.Contains($set)) {
            throw "Unknown patch set $set."
        }
        foreach ($patch in $profile.patchSets[$set]) {
            $patchFile = Get-VerifiedFile $patch
            Invoke-Checked git @('-C', $source, 'apply', '--check', $patchFile)
            Invoke-Checked git @('-C', $source, 'apply', $patchFile)
        }
    }

    $compilerArchive = Get-VerifiedFile $profile.toolchain
    $sevenZip = Get-Command 7z.exe -ErrorAction SilentlyContinue
    if ($sevenZip) {
        $extract = $sevenZip.Source
    } else {
        $extract = Join-Path $env:ProgramFiles '7-Zip\7z.exe'
    }
    Invoke-Checked $extract @('x', '-y', "-o$toolRoot", $compilerArchive)
    $compiler = Join-Path $toolRoot $profile.toolchain.directory
    $compilerBin = Join-Path $compiler 'bin'
    $env:Path = "$compilerBin;$env:SystemRoot\System32;$env:SystemRoot"
    Invoke-Checked (Join-Path $compilerBin 'gcc.exe') @('-v')
    $make = Join-Path $compilerBin 'mingw32-make.exe'
    $makeArgs = @("CCHOME=$compiler", "INST_TOP=$install", 'USE_NO_REGISTRY=define',
        "PLMAKE=$make")
    Push-Location (Join-Path $source 'win32')
    try {
        Invoke-Checked $make ($makeArgs + @("-j$Jobs"))
        Invoke-Checked $make ($makeArgs + @('test-notty'))
        Invoke-Checked $make ($makeArgs + @('install'))
    } finally {
        Pop-Location
    }

    $perlBin = Join-Path $install 'bin'
    foreach ($dll in 'libgcc_s_seh-1.dll', 'libstdc++-6.dll', 'libwinpthread-1.dll') {
        Copy-Item -LiteralPath (Join-Path $compilerBin $dll) -Destination $perlBin
    }
    $executable = Join-Path $perlBin 'perl.exe'
    $env:Path = "$env:SystemRoot\System32;$env:SystemRoot"
    $actual = & $executable -e 'print substr($^V, 1)'
    if ($LASTEXITCODE -ne 0 -or $actual -ne $PerlVersion) {
        throw "Profile requested Perl $PerlVersion but the installed interpreter reported '$actual'."
    }
    & $executable -V | Tee-Object -FilePath (Join-Path $logs 'perl-V.txt')
    if ($LASTEXITCODE -ne 0) { throw 'perl -V failed.' }
} finally {
    $env:Path = $oldPath
    foreach ($name in $environmentNames) {
        [Environment]::SetEnvironmentVariable($name, $oldEnvironment[$name])
    }
    Stop-Transcript
}
