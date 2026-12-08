[CmdletBinding()]
param([Parameter(Mandatory)] [string] $Root)

$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Root) { throw 'Use a fresh test directory.' }
$logs = Join-Path $Root 'logs'
$null = New-Item -ItemType Directory -Path $logs
Start-Transcript -LiteralPath (Join-Path $logs 'smoke.txt')
try {
    $archive = Join-Path $Root 'release-031.7z'
    $url = 'https://netix.dl.sourceforge.net/project/citrusperl/Perl%205.24.1/citrusperl-standard-52401-msw-x64-031.7z'
    & curl.exe --fail --location --silent --show-error --retry 3 --output $archive $url
    if ($LASTEXITCODE -ne 0) { throw 'Release 031 download failed.' }
    $digest = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash
    if ($digest -ine '329d5dc67954d45566b2520e397743a49cb13f64e09cc2fea8938c352a3ddf6b') {
        throw "Unexpected release 031 SHA-256: $digest"
    }
    Write-Host "SourceForge release 031 SHA-256: $digest"
    & (Join-Path $env:ProgramFiles '7-Zip\7z.exe') x -y "-o$Root" $archive
    if ($LASTEXITCODE -ne 0) { throw 'Release 031 extraction failed.' }
    $runtime = Join-Path $Root 'perl'
    $bin = Join-Path $runtime 'bin'
    $env:Path = "$bin;$env:SystemRoot\System32;$env:SystemRoot"
    foreach ($name in 'PERL5LIB', 'PERLLIB', 'PERL5OPT', 'PERL_LOCAL_LIB_ROOT') {
        [Environment]::SetEnvironmentVariable($name, $null)
    }
    $process = Start-Process -FilePath (Join-Path $bin 'relocateperl.exe') -WorkingDirectory $runtime -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw "Relocation exit code: $($process.ExitCode)." }
    $perl = Join-Path $bin 'perl.exe'
    & $perl -V
    if ($LASTEXITCODE -ne 0) { throw 'perl -V failed.' }
    & $perl (Join-Path $PSScriptRoot 'test-citrus031.pl') $runtime
    if ($LASTEXITCODE -ne 0) { throw 'Citrus 031 runtime smoke test failed.' }
} finally {
    Stop-Transcript
}
