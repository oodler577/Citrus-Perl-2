param(
    [Parameter(Mandatory)] [string] $PerlVersion,
    [Parameter(Mandatory)] [string] $BuildRoot,
    [Parameter(Mandatory)] [string] $OutputDirectory
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$repo = Split-Path $PSScriptRoot -Parent
$profile = Get-Content "$repo/build/windows-x64.json" -Raw | ConvertFrom-Json -AsHashtable
$build = Join-Path $BuildRoot "perl-$PerlVersion-msw-x64-$($profile.citrusRelease)"
$name = "citrus-perl-2-windows-x64-perl-$PerlVersion"
$stage = Join-Path $BuildRoot $name
$null = New-Item -ItemType Directory $stage, $OutputDirectory
Copy-Item -LiteralPath "$build/perl" -Destination "$stage/perl" -Recurse
Copy-Item -LiteralPath "$build/logs" -Destination "$stage/build-logs" -Recurse
$null = New-Item -ItemType Directory "$stage/launcher-templates", "$stage/licenses"
Copy-Item -LiteralPath "$build/launcher/msw/x64/citrusexec.exe", "$build/launcher/msw/x64/cpwinhelper.exe" -Destination "$stage/launcher-templates"
Copy-Item -LiteralPath "$PSScriptRoot/README-runtime.md" -Destination "$stage/README.md"
Copy-Item -LiteralPath "$repo/build/test-wx-sqlite.pl" -Destination "$stage/test-wx-sqlite.pl"
$vendor = "$stage/perl/vendor/lib"
$null = New-Item -ItemType Directory "$stage/perl/apps", "$stage/perl/vendor/bin", $vendor -Force
foreach ($moduleTree in 'citrus', 'cpframework', 'msys') {
    Get-ChildItem -LiteralPath "$repo/perllib/$moduleTree" |
        Copy-Item -Destination $vendor -Recurse -Force
}
Copy-Item -LiteralPath "$PSScriptRoot/Citrus-Portable.pm" -Destination "$vendor/Citrus.pm"
Copy-Item -LiteralPath "$PSScriptRoot/citrusutils.pl" -Destination "$stage/perl/apps/citrusutils.pl"
Copy-Item -LiteralPath "$stage/launcher-templates/cpwinhelper.exe" -Destination "$stage/perl/vendor/bin/cpwinhelper.exe"
$packPerl = "$stage/perl/bin/perl.exe"
& $packPerl -f "-I$vendor" -MCitrus::Utils::Portable -e 'Citrus::Utils::Portable::launcher(@ARGV)' -- $stage 'apps/citrusutils.pl' citrusutils 1
if ($LASTEXITCODE -ne 0) { throw 'Could not create the Citrus Utilities launcher.' }

Copy-Item -LiteralPath "$repo/licenses/perl", "$repo/licenses/wxWidgets", "$repo/licenses/mingw" -Destination "$stage/licenses" -Recurse
$source = "$build/perl-$PerlVersion"
foreach ($file in 'Artistic', 'Copying', 'README') {
    if (Test-Path -LiteralPath "$source/$file" -PathType Leaf) {
        Copy-Item -LiteralPath "$source/$file" -Destination "$stage/licenses/perl/$file"
    }
}
foreach ($module in Get-ChildItem -LiteralPath "$build/modules" -Directory) {
    $notices = @(Get-ChildItem -LiteralPath $module.FullName -File |
        Where-Object { $_.Name -match '^(COPYING|LICENSE|COPYRIGHT|ARTISTIC|README)([._-].*)?$' })
    if ($notices.Count) {
        $dest = New-Item -ItemType Directory "$stage/licenses/$($module.Name)"
        $notices | Copy-Item -Destination $dest.FullName
    }
}
$archive = Join-Path $OutputDirectory "$name.zip"
$tar = "$env:SystemRoot/System32/tar.exe"
& $tar -a -cf $archive -C $BuildRoot $name
if ($LASTEXITCODE -ne 0) { throw 'Could not make the runtime ZIP.' }
$extract = Join-Path $env:RUNNER_TEMP 'Extracted Citrus Perl'
$null = New-Item -ItemType Directory $extract
& $tar -xf $archive -C $extract
if ($LASTEXITCODE -ne 0) { throw 'Could not extract the runtime ZIP.' }

# Remove the original install path before testing to catch hidden dependencies.
Move-Item -LiteralPath "$build/perl" -Destination "$build/original-perl"
$env:PATH = "$env:SystemRoot\System32;$env:SystemRoot"
foreach ($var in 'PERL5LIB', 'PERLLIB', 'PERL5OPT', 'PERL_LOCAL_LIB_ROOT') {
    [Environment]::SetEnvironmentVariable($var, $null)
}
$root = Join-Path $extract $name
$perl = "$root/perl/bin/perl.exe"
$log = Join-Path $OutputDirectory "$name-extracted.txt"
$actual = & $perl -f -e 'print substr($^V, 1)'
if ($LASTEXITCODE -ne 0 -or $actual -ne $PerlVersion) { throw "Unexpected extracted Perl version: $actual" }
& $perl -f -V | Tee-Object -FilePath $log
if ($LASTEXITCODE -ne 0) { throw 'Extracted perl -V failed.' }
& $perl -f "$root/test-wx-sqlite.pl" | Tee-Object -FilePath $log -Append
if ($LASTEXITCODE -ne 0) { throw 'Extracted Wx and SQLite smoke test failed.' }

$gui = Start-Process -FilePath "$root/perl/bin/citrusutils.exe" -WorkingDirectory $env:RUNNER_TEMP -PassThru
try {
    $deadline = [DateTime]::UtcNow.AddSeconds(25)
    do {
        Start-Sleep -Milliseconds 250
        $gui.Refresh()
        if ($gui.HasExited) { throw "Citrus Utilities exited: $($gui.ExitCode)" }
    } until ($gui.MainWindowTitle -eq 'Citrus Perl 2 Utilities' -or [DateTime]::UtcNow -ge $deadline)
    if ($gui.MainWindowTitle -ne 'Citrus Perl 2 Utilities') { throw 'Citrus Utilities main window did not open.' }
    'Opened relocated Citrus Utilities' | Tee-Object -FilePath $log -Append
} finally {
    if (-not $gui.HasExited) { Stop-Process -Id $gui.Id }
    $gui.Dispose()
}

# Verify the two portable operations exposed by the restored tabs.
$app = "$root/perl/apps/portable-probe.pl"
'print "Citrus dependent executable OK\n";' | Set-Content -LiteralPath $app -Encoding ascii
$modules = "$root/perl/vendor/lib"
& $perl -f "-I$modules" -MCitrus::Utils::Portable -e 'Citrus::Utils::Portable::launcher(@ARGV)' -- $root 'apps/portable-probe.pl' 'portable-probe' 0
if ($LASTEXITCODE -ne 0) { throw 'Could not build the dependent executable.' }
$customZip = Join-Path $env:RUNNER_TEMP 'Citrus custom verification.zip'
& $perl -f "-I$modules" -MCitrus::Utils::Portable -e 'Citrus::Utils::Portable::distribution(@ARGV, q{})' -- $root $customZip 'Citrus Custom'
if ($LASTEXITCODE -ne 0) { throw 'Could not build a custom distribution.' }
$custom = Join-Path $env:RUNNER_TEMP 'Custom distribution recipient'
$null = New-Item -ItemType Directory $custom
& $tar -xf $customZip -C $custom
if ($LASTEXITCODE -ne 0) { throw 'Could not extract the custom distribution.' }
$probe = & "$custom/Citrus Custom/perl/bin/portable-probe.exe"
if ($LASTEXITCODE -ne 0 -or $probe -ne 'Citrus dependent executable OK') {
    throw 'The dependent executable did not run from the relocated custom distribution.'
}
'Ran dependent executable from a relocated custom distribution' | Tee-Object -FilePath $log -Append
