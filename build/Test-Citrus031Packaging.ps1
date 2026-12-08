[CmdletBinding()]
param([Parameter(Mandatory)] [string] $Root)

$ErrorActionPreference = 'Stop'
$logs = Join-Path $Root 'logs'
$log = Join-Path $logs 'packaging.txt'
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

    $offlineCreator = Join-Path $Root 'creator-offline'
    Move-Item -LiteralPath $runtime -Destination $offlineCreator
    try {
        $target = Join-Path $stage 'perl'
        $env:Path = "$env:SystemRoot\System32;$env:SystemRoot"
        $process = Start-Process -FilePath (Join-Path $target 'bin\relocateperl.exe') -WorkingDirectory $target -Wait -PassThru
        if ($process.ExitCode -ne 0) { throw "Recipient relocation exit code: $($process.ExitCode)." }
        $expectedRoot = $target.Replace('\', '/')
        & (Join-Path $target 'bin\perl.exe') -MCitrus -e 'print Citrus::RootPath()'
        if ($LASTEXITCODE -ne 0) { throw 'Recipient could not load Citrus.' }
        # The published 031 tree lists this DLL in the private assembly manifest but ships it only in bin.
        $threadDll = Join-Path $target 'apps\CPerlDepExec\libwinpthread-1.dll'
        if (!(Test-Path -LiteralPath $threadDll -PathType Leaf)) {
            Copy-Item -LiteralPath (Join-Path $target 'bin\libwinpthread-1.dll') -Destination $threadDll
            Write-Host 'Staged the missing manifest-listed DLL in the extracted recipient tree.'
        }
        foreach ($name in 'package-probe-console', 'package-probe') {
            $receipt = Join-Path $stage "$name-receipt.txt"
            $launcher = Start-Process -FilePath (Join-Path $target "apps\$name.exe") -WorkingDirectory $stage -ArgumentList ('"' + $receipt + '"') -PassThru -RedirectStandardOutput (Join-Path $logs "$name-out.txt") -RedirectStandardError (Join-Path $logs "$name-error.txt")
            if (!$launcher.WaitForExit(45000)) {
                $launcher.Refresh()
                $title = $launcher.MainWindowTitle
                Stop-Process -Id $launcher.Id -ErrorAction SilentlyContinue
                throw "$name did not exit within 45 seconds. Window title was '$title'."
            }
            if ($launcher.ExitCode -ne 0) { throw "$name exit code: $($launcher.ExitCode)." }
            $observed = Get-Content -LiteralPath $receipt -Raw
            if (!$observed.StartsWith("$expectedRoot|v5.24.1|", [StringComparison]::OrdinalIgnoreCase)) {
                throw "$name reported the wrong runtime: $observed"
            }
            Write-Host "$name returned $observed"
        }
    } finally {
        Move-Item -LiteralPath $offlineCreator -Destination $runtime
    }
} finally {
    Stop-Transcript
}
