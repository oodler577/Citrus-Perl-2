# History and architecture

Mark Dootson announced Citrus Perl in February 2011 as a common desktop Perl development environment across Windows, Linux and Mac OS X. wxPerl supplied the GUI toolkit. He also offered a Citrus Pack for Strawberry Perl users. In 2012 he documented the Citrus Utilities GUI, which could relocate Perl, build a customized distribution and generate native launchers for applications. [2011 announcement](https://www.nntp.perl.org/group/perl.wxperl.users/2011/02/msg7832.html) · [2012 walkthrough](https://binaryperl.blogspot.com/2012/04/)

Release 031, uploaded April 17, 2017, contains Perl 5.24.1 and wxPerl built against wxWidgets 3.0.2. Its source baseline bundles Wx 0.9929 and Alien::wxWidgets 0.68 and includes the DBI drivers for SQLite, PostgreSQL and MySQL. SourceForge lists Windows and Linux builds for x86 and x64 and an Intel x64 Mac disk image. SourceForge also kept the older 5.16.3 releases, package updates and Windows MinGW toolchains. [Release directory](https://sourceforge.net/projects/citrusperl/files/Perl%205.24.1/) · [Vendored modules](https://sourceforge.net/p/citrusperl/code/HEAD/tree/trunk/modsource/) · [Windows compilers](https://sourceforge.net/projects/citrusperl/files/mingw_for_perl/)

## What Citrus installed

| Part | Role |
| --- | --- |
| Perl tree | The original archives extract into a top-level `perl` directory. Relocation makes the selected destination the active installation. The original help documents that first launch can trigger relocation. |
| Citrus runtime | `Citrus.pm` reports the distribution identity and exposes helpers such as `Citrus::RootPath()` for finding resources relative to the active runtime. |
| Citrus Utilities | The GUI ties together installation management, executable generation, custom distributions and package management. |
| Dependent executable | A native launcher wraps a Perl script. On Windows the script is stored as `scripts/NAME.xpl`, and the launcher relies on its runtime and, when moved outside the tree, the `CPerlDepExec` companion directory. A GUI launcher can suppress the console. |
| Custom distribution | Utilities assembles an archive of the customized Perl tree, including the modules, scripts and resources installed there. A custom post-relocation install script can finish setup on the recipient’s machine. |

The source file named `Citrus::Packager` is a placeholder. The documented application workflow lives in Citrus Utilities and its distribution and executable code. Cava Packager was a separately discussed product. [Executable help](https://svn.code.sf.net/p/citrusperl/code/trunk/perllib/citrus/auto/share/dist/Citrus/app/res/help/en/createexecutable.htm) · [Distribution help](https://svn.code.sf.net/p/citrusperl/code/trunk/perllib/citrus/auto/share/dist/Citrus/app/res/help/en/createdistribution.htm) · [Packager stub](https://sourceforge.net/p/citrusperl/code/HEAD/tree/trunk/packager/perl/lib/Citrus/Packager.pm)

## Reading the build tree

| Path | Contents |
| --- | --- |
| `perlsource/`, `libsource/`, `modsource/` | Perl and its Citrus patch, native library sources, Perl-module archives and patches. |
| `scripts/` and `scripts/packs/` | Build entry points and package creation, installation, testing and repository assembly. |
| `perllib/build/` | Build configuration and package definitions, including the sample local test configuration. |
| `perllib/citrus/`, `citrusexec/` | Perl runtime/Utilities helpers and native executable sources. |
| `templates/`, `resource/`, `env/`, `win32/` | Distribution skeletons, platform assets, build environments and Windows tooling. |
| `licenses/` | Notices for Perl and separately licensed dependencies. |

On Windows, `scripts/prepare_perl.pl` calls for an MSYS2 shell and accepts an architecture argument such as `x64`. The downstream `scripts/buildall.pl` checks that it is running under native Perl and expects a local database-test configuration under the historical build tree. It assembles package groups for core/runtime components, native executables, crypto, networking, database support and Wx. Read these scripts with the local configuration example before using them as a build recipe. [Preparation stage](https://sourceforge.net/p/citrusperl/code/HEAD/tree/trunk/scripts/prepare_perl.pl) · [Packaging stage](https://sourceforge.net/p/citrusperl/code/HEAD/tree/trunk/scripts/buildall.pl)

Citrus’s own license help applies the distributed Perl terms to Citrus Perl, Citrus Utilities and Citrus Executable. Bundled dependencies have their own terms. [Citrus license](https://svn.code.sf.net/p/citrusperl/code/trunk/perllib/citrus/auto/share/dist/Citrus/app/res/help/en/license.htm) · [Perl license](https://dev.perl.org/licenses/)
