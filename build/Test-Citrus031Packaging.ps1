[CmdletBinding()]
param([Parameter(Mandatory)] [string] $Root)

$ErrorActionPreference = 'Stop'
$log = Join-Path $Root 'logs\packaging.txt'
Start-Transcript -LiteralPath $log
try {
    $runtime = Join-Path $Root 'perl'
    $stage = Join-Path $Root 'recipient'
    $bin = Join-Path $runtime 'bin'
    $env:Path = "$bin;$env:SystemRoot\System32;$env:SystemRoot"
    $script = Join-Path $bin 'test-citrus031-package.pl'
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'test-citrus031-package.pl') -Destination $script
    try {
        & (Join-Path $bin 'perl.exe') $script
        if ($LASTEXITCODE -ne 0) { throw "Historical packaging failed with exit code $LASTEXITCODE." }
    } finally {
        Remove-Item -LiteralPath $script
    }
    $archive = @(Get-ChildItem (Join-Path $runtime 'distribution') -Filter 'citrusarchiveprobe-*.7z' -File)
    if ($archive.Count -ne 1) { throw 'Expected one archive created by Citrus Utilities.' }
    Get-FileHash -LiteralPath $archive[0].FullName -Algorithm SHA256
    & (Join-Path $env:ProgramFiles '7-Zip\7z.exe') x -y "-o$stage" $archive[0].FullName
    if ($LASTEXITCODE -ne 0) { throw 'Generated archive did not extract.' }

    $target = Join-Path $stage 'perl'
    $env:Path = "$env:SystemRoot\System32;$env:SystemRoot"
    $process = Start-Process -FilePath (Join-Path $target 'bin\relocateperl.exe') -WorkingDirectory $target -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw "Recipient relocation exit code: $($process.ExitCode)." }
    $receipt = Join-Path $stage 'launcher-receipt.txt'
    $launcher = Start-Process -FilePath (Join-Path $target 'apps\package-probe.exe') -WorkingDirectory $stage -ArgumentList ('"' + $receipt + '"') -PassThru
    if (!$launcher.WaitForExit(45000)) {
        Stop-Process -Id $launcher.Id
        throw 'Historical launcher did not exit within 45 seconds.'
    }
    if ($launcher.ExitCode -ne 0) { throw "Packaged launcher exit code: $($launcher.ExitCode)." }
    $observed = Get-Content -LiteralPath $receipt -Raw
    $expectedRoot = $target.Replace('\', '/')
    if (!$observed.StartsWith("$expectedRoot|v5.24.1|", [StringComparison]::OrdinalIgnoreCase)) {
        throw "The generated launcher reported the wrong runtime: $observed"
    }
    Write-Host $observed
} finally {
    Stop-Transcript
}
