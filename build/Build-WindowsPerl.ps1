[CmdletBinding()]
param(
    [string] $PerlVersion,
    [switch] $WithWx,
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
$environmentNames = 'PERL5LIB', 'PERLLIB', 'PERL5OPT', 'PERL_LOCAL_LIB_ROOT', 'PERL_MB_OPT', 'PERL_MM_OPT', 'MAKEFLAGS', 'HARNESS_OPTIONS'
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
        'PLMAKE=mingw32-make')
    Push-Location (Join-Path $source 'win32')
    try {
        Invoke-Checked $make ($makeArgs + @("-j$Jobs"))
        $env:HARNESS_OPTIONS = "j$Jobs"
        Invoke-Checked $make ($makeArgs + @('test-notty'))
        [Environment]::SetEnvironmentVariable('HARNESS_OPTIONS', $null)
        Invoke-Checked $make ($makeArgs + @('install'))
    } finally {
        Pop-Location
    }

    $perlBin = Join-Path $install 'bin'
    foreach ($dll in 'libgcc_s_seh-1.dll', 'libstdc++-6.dll', 'libwinpthread-1.dll') {
        Copy-Item -LiteralPath (Join-Path $compilerBin $dll) -Destination $perlBin
    }
    $executable = Join-Path $perlBin 'perl.exe'
    $env:Path = "$perlBin;$compilerBin;$env:SystemRoot\System32;$env:SystemRoot"
    $launcher = Join-Path $build 'launcher'
    $repoRoot = Split-Path $PSScriptRoot -Parent
    Copy-Item -LiteralPath (Join-Path $repoRoot 'citrusexec') -Destination $launcher -Recurse
    $launcherBinaries = Join-Path $launcher 'msw\x64'
    foreach ($name in 'citrusexec.exe', 'cpwinhelper.exe') {
        Remove-Item -LiteralPath (Join-Path $launcherBinaries $name) -Force
    }
    $perlImportLibrary = & $executable -MConfig -e 'print $Config{libperl}'
    if ($LASTEXITCODE -ne 0 -or $perlImportLibrary -notmatch '^lib(perl[0-9]+)\.a$') {
        throw "Unexpected import library for the compiled Perl: '$perlImportLibrary'."
    }
    $linkPerl = "-l$($Matches[1])"
    Push-Location $launcher
    try {
        Invoke-Checked $make @('-f', 'makefile.gcc', 'exec', 'CITRUSARCH64=1',
            "CITRUSROOT=$($install.Replace('\', '/'))", "LIBPERL=$linkPerl", 'CITRUS_CRT_LIB=')
    } finally {
        Pop-Location
    }
    foreach ($name in 'citrusexec.exe', 'cpwinhelper.exe') {
        $binary = Join-Path $launcherBinaries $name
        if (!(Test-Path -LiteralPath $binary -PathType Leaf)) { throw "Missing newly built launcher $binary" }
        Get-FileHash -LiteralPath $binary -Algorithm SHA256
    }
    if ($WithWx) {
        $moduleRoot = Join-Path $build 'modules'
        $null = New-Item -ItemType Directory -Path $moduleRoot
        foreach ($module in $profile.dependencies) {
            $archive = Get-VerifiedFile $module
            $directory = [IO.Path]::GetFileName($archive) -replace '\.(tar\.gz|tgz)$', ''
            Invoke-Checked "$env:SystemRoot\System32\tar.exe" @('-xzf', $archive, '-C', $moduleRoot)
            Push-Location (Join-Path $moduleRoot $directory)
            try {
                switch ($module.build) {
                    'make' {
                        Invoke-Checked $executable @('Makefile.PL')
                        Invoke-Checked $make @()
                        Invoke-Checked $make @('test')
                        Invoke-Checked $make @('install')
                    }
                    'build' {
                        Invoke-Checked $executable @('Build.PL')
                        Invoke-Checked $executable @('Build')
                        # XSpp is exercised by the Wx build and its tests. Its own test-only dependencies are outside this trial.
                        Invoke-Checked $executable @('Build', 'install')
                    }
                    'alien-wxwidgets' {
                        $wx = Get-VerifiedFile $profile.wxWidgets
                        Copy-Item -LiteralPath $wx -Destination .
                        Invoke-Checked $executable @('Build.PL', '--wxWidgets-build',
                            "--wxWidgets-version=$($profile.wxWidgets.version)", '--wxWidgets-source=tar.bz2',
                            '--wxWidgets-build-opengl')
                        Invoke-Checked $executable @('Build')
                        Invoke-Checked $executable @('Build', 'test')
                        Invoke-Checked $executable @('Build', 'install')
                    }
                    default { throw "Unknown module build method $($module.build)." }
                }
            } finally {
                Pop-Location
            }
        }
    }

    $env:Path = "$env:SystemRoot\System32;$env:SystemRoot"
    $actual = & $executable -e 'print substr($^V, 1)'
    if ($LASTEXITCODE -ne 0 -or $actual -ne $PerlVersion) {
        throw "Profile requested Perl $PerlVersion but the installed interpreter reported '$actual'."
    }
    & $executable -V | Tee-Object -FilePath (Join-Path $logs 'perl-V.txt')
    if ($LASTEXITCODE -ne 0) { throw 'perl -V failed.' }
    if ($WithWx) {
        Invoke-Checked $executable @((Join-Path $PSScriptRoot 'test-wx-sqlite.pl'))
    }

    # Move the installed tree so a lookup into the original install path cannot pass by accident.
    $relocated = Join-Path $build 'relocated Perl'
    Move-Item -LiteralPath $install -Destination $relocated
    try {
        $movedPerl = Join-Path $relocated 'bin\perl.exe'
        Invoke-Checked $movedPerl @('-MCwd', '-MConfig', '-MFile::Spec', '-e',
            'die unless $Config{ptrsize} == 8; print qq(Relocated Perl $^V: @INC\n);')
        if ($WithWx) {
            Invoke-Checked $movedPerl @((Join-Path $PSScriptRoot 'test-wx-sqlite.pl'))
        }
    } finally {
        Move-Item -LiteralPath $relocated -Destination $install
    }
} finally {
    $env:Path = $oldPath
    foreach ($name in $environmentNames) {
        [Environment]::SetEnvironmentVariable($name, $oldEnvironment[$name])
    }
    Stop-Transcript
}
