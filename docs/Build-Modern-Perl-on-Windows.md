# Build modern Citrus Perl on Windows x64

This procedure recreates the Citrus Perl 2 build preview from upstream Perl source. It uses the Citrus approach of building Perl and its native modules together with one compiler, then compiling the recovered Citrus launchers against that Perl. It starts from CPAN source tarballs. Strawberry Perl has its own distribution and release numbers.

The tested profiles are Perl **5.42.3** and **5.44.0**, with 5.44.0 selected when `-PerlVersion` is omitted. Both were tested with MinGW-w64 UCRT on a native Windows Server 2022 x64 runner. The commands below use the exact build source from [CI run 47959484352](https://github.com/oodler577/Citrus-Perl-2/actions/runs/47959484352). The [Windows modernization log](https://github.com/oodler577/Citrus-Perl-2/wiki/Windows-Modernization) records the historical path from Citrus 031 to these builds.

## 1. Prepare the Windows host

Install **64-bit PowerShell 7**, **Git for Windows** and **7-Zip**. The builder finds `7z.exe` on `PATH` or at `%ProgramFiles%\7-Zip\7z.exe`. It needs Windows `curl.exe` and `tar.exe`, outbound HTTPS to fetch the sources in the profile, and a writable local drive with room for the compiler, two independent source trees and the installed runtimes. Run the Wx smoke test in a Windows session that can create a GUI window.

Open PowerShell 7 and check the prerequisites.

```powershell
$PSVersionTable.PSVersion
[Environment]::Is64BitProcess
Get-Command git, curl.exe, tar.exe
$sevenZip = Get-Command 7z.exe -ErrorAction SilentlyContinue
if (!$sevenZip -and !(Test-Path "$env:ProgramFiles\7-Zip\7z.exe")) {
    throw 'Install 7-Zip or put 7z.exe on PATH.'
}
```

Use a short local build root, such as `C:\citrus-build`. The upstream makefile receives this path directly. The builder accepts only a drive-letter path without spaces or shell metacharacters. The build downloads its own compiler and does not require an existing Perl, Strawberry Perl or MSYS2.

## 2. Check out the tested build source

```powershell
git clone --single-branch --branch modernize/perl-build-profiles https://github.com/oodler577/Citrus-Perl-2.git
Set-Location .\Citrus-Perl-2
git switch --detach 4fc61255bc9263988fffa113d0e3aecddc7ce575
git rev-parse HEAD
```

[`build/windows-x64.json`](../build/windows-x64.json) pins the toolchain, Perl tarballs, patch order, CPAN distributions and wxWidgets source. [`build/Build-WindowsPerl.ps1`](../build/Build-WindowsPerl.ps1) verifies each HTTPS download against its SHA-256 before extraction or patching.

| Input | Pin in the tested profile |
| --- | --- |
| WinLibs toolchain | GCC 14.2.0, x86_64 POSIX threads and SEH, MinGW-w64 UCRT 12.0.0 rev 3 |
| Perl 5.42.3 | `perl-5.42.3.tar.gz` from CPAN, SHA-256 `1137740985837b5cdf15f0cfab932279dcb4352f912fed6fc144e8b4f0823627` |
| Perl 5.44.0 | `perl-5.44.0.tar.gz` from CPAN, SHA-256 `3b855066b92491cb40e86affb1ca57d1a388aa43e51b91c7806a32c2f65f96c3` |
| Perl patches | For both profiles, apply upstream patches `568e6fd238867bb9e99fa3f47cba3169009239e0` and `54cf3d44cbbedd17d774e9a37921963e8fd5d0cb` in that order |
| Native modules and prerequisites | Module-Build 0.4234, Module-Pluggable 6.4, ExtUtils-XSpp 0.19, DBI 1.656, DBD::SQLite 1.78, Alien::wxWidgets 0.73, wxWidgets 3.2.8, Wx 3.011 |

## 3. Build and test each Perl

Run each command from the repository root. `-WithWx` builds the full set of pinned GUI and SQLite dependencies and runs their smoke test. Omit it to build the core interpreter and launchers only. `-Jobs 4` matches the native CI run and controls core compilation and parallel core testing. If a run fails, keep its log and retry with a fresh `-BuildRoot`, such as `C:\citrus-retry`. The script stops if the requested version's build directory already exists.

```powershell
pwsh -NoProfile -File .\build\Build-WindowsPerl.ps1 -PerlVersion 5.42.3 -BuildRoot C:\citrus-build -Jobs 4 -WithWx
pwsh -NoProfile -File .\build\Build-WindowsPerl.ps1 -PerlVersion 5.44.0 -BuildRoot C:\citrus-build -Jobs 4 -WithWx
```

The script executes these steps independently for each version.

1. It clears inherited Perl library and build settings, extracts the upstream Perl tarball, then checks and applies the profile's patches with `git apply --check` and `git apply`.
2. It extracts the pinned compiler, limits `PATH` to that toolchain and Windows system paths, and invokes `mingw32-make` in the upstream `win32` directory. It sets `CCHOME` to the compiler directory, `INST_TOP` to the version's install tree, `USE_NO_REGISTRY=define` and `PLMAKE=mingw32-make`. It compiles with `-j4`, runs `test-notty` with `HARNESS_OPTIONS=j4` and runs `install` after the tests pass.
3. It copies `libgcc_s_seh-1.dll`, `libstdc++-6.dll` and `libwinpthread-1.dll` into the installed `perl\bin`. It obtains the import library from the new Perl's `Config{libperl}`, then builds fresh `citrusexec.exe` and `cpwinhelper.exe` using `citrusexec/makefile.gcc`, `CITRUSARCH64=1` and `CITRUS_CRT_LIB=`. The two profiles link to `libperl542.a` and `libperl544.a` respectively.
4. With `-WithWx`, it builds the dependencies in profile order against the new interpreter. MakeMaker distributions use `Makefile.PL`, `mingw32-make`, `mingw32-make test` and `mingw32-make install`. Alien::wxWidgets uses `Build.PL --wxWidgets-build --wxWidgets-version=3.2.8 --wxWidgets-source=tar.bz2 --wxWidgets-build-opengl` followed by `Build`, `Build test` and `Build install`. It builds and installs ExtUtils::XSpp with Module::Build. XSpp's own test-only dependencies are outside this build and its generated bindings are exercised by the Wx build and tests.
5. It verifies the installed version and runs `perl -V` with a system-only `PATH`. With `-WithWx`, it also runs `build/test-wx-sqlite.pl`. The script creates and reopens a SQLite file, checks the saved row and opens a Wx frame that closes after a timer event. It moves the entire installation to `relocated Perl`, where the original installation path is absent, then checks the relocated x64 core and repeats the Wx/SQLite smoke test before restoring the install tree.

## 4. Find and verify the results

Under `C:\citrus-build`, each run creates `perl-<version>-msw-x64-1`. The trailing `1` is `citrusRelease` in the profile.

| Path inside a version's build directory | Contents |
| --- | --- |
| `perl\bin\perl.exe` | Installed interpreter, with the compiler runtime DLLs in the same directory |
| `perl\` | Installed local runtime and, with `-WithWx`, its installed modules |
| `launcher\msw\x64\` | Fresh Citrus native launcher executables |
| `logs\build.txt` | Build and test transcript, including the compiler version and launcher digests |
| `logs\perl-V.txt` | Installed interpreter configuration |
| `logs\windows-x64.json` | The input profile copied at build time |
| `downloads\` | Verified source, patch and compiler downloads |

To inspect a run independently, select that tree's absolute executable path. Use the repository root for the smoke script.

```powershell
$version = '5.44.0'   # Use '5.42.3' to inspect the other tree.
$build = "C:\citrus-build\perl-$version-msw-x64-1"
$perl = Join-Path $build 'perl\bin\perl.exe'
& $perl -V:version -V:archname -V:cc
if ($LASTEXITCODE -ne 0) { throw 'perl -V failed.' }
& $perl .\build\test-wx-sqlite.pl
if ($LASTEXITCODE -ne 0) { throw 'Wx and SQLite smoke test failed.' }
Get-FileHash (Join-Path $build "downloads\perl-$version.tar.gz") -Algorithm SHA256
```

Expect `MSWin32-x64-multi-thread` and the selected Perl version. A run built with `-WithWx` reports Wx `3.011`, wxWidgets `3.2.8`, DBI `1.656` and DBD::SQLite `1.78`. It ends the smoke test with `Loaded Wx, ran a GUI event loop, and queried SQLite.` The build transcript contains that message twice, once for the initial installation and once for the moved tree.

| Native CI job | Result |
| --- | --- |
| [Perl 5.42.3](https://github.com/oodler577/Citrus-Perl-2/actions/runs/47959484352/job/147117920537) | Core tests, launcher build, native module tests and both Wx/SQLite smoke checks passed. |
| [Perl 5.44.0](https://github.com/oodler577/Citrus-Perl-2/actions/runs/47959484352/job/147117920510) | Core tests, launcher build, native module tests and both Wx/SQLite smoke checks passed. |
| [Original Citrus 031 packaging](https://github.com/oodler577/Citrus-Perl-2/actions/runs/47959484352/job/147117841077) | The separately extracted historical runtime ran both application launchers. |
| [Historical 5.24.1 source rebuild](https://github.com/oodler577/Citrus-Perl-2/actions/runs/47959484352/job/147117841432) | The build reached the core tests. Four assertions failed before installation in the separate historical job. |

Both native modern jobs completed the DBD::SQLite suite, including `t/33_non_latin_path.t`. The modern preview ZIPs contain the launcher executables and CI logs. The build procedure generates the local runtime tree. The release packager exercises the [Utilities GUI and portable build operations](Citrus-Utilities-on-Windows.md). Windows 10 and 11 desktop acceptance remains open.

## 5. Add another upstream Perl version

1. On the modernization branch, add the exact version under `perl` in `build/windows-x64.json`, together with its CPAN tarball URL and SHA-256. Review the source and its release notes to assign applicable `patchSets`. Keep the compiler and dependency pins fixed for the first run so any regressions can be traced to the version change.
2. Run the same build command with the new `-PerlVersion`, a fresh build directory and `-WithWx`. Review `logs\build.txt` for the core test totals, module testing and relocated-tree smoke checks. Confirm that the generated launcher hashes and `perl -V` were recorded. Build XS modules separately for every Perl profile.
3. Commit and push the profile change. [The Windows CI workflow](../.github/workflows/windows-perl-build.yml) reads the version matrix from the profile and repeats the full test on `windows-2022`. Keep the job link, Git commit, copied profile, transcript and `perl -V` output with the build record. Change `defaultPerl` when the new version is ready to become the default.

To diagnose a failed run, start at the end of `logs\build.txt`. A hash mismatch needs an input check against the pinned profile. A patch failure needs a check of whether the patch already exists in that version, or needs a version-specific upstream backport. A link failure can be traced from `Config{libperl}` and the launcher make invocation in the transcript. For a module or relocation failure, compare the affected job and its compiler and Perl configuration with the previous passing profile.
